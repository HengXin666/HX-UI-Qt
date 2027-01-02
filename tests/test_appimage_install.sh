#!/usr/bin/env bash
# packaging/hx-appimage-install.sh against releases on disk (file:// base) with fake AppImages (true / false with the
# type 2 magic) and a fake systemctl: install, upgrade, rollback, rejected versions, checksum and self-test failures,
# a unit that fails or confirms, pruning, a legacy plain file, and a swap record written by HX-UI-Qt (QJsonDocument)
set -euo pipefail
SCRIPT="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
d="$(mktemp -d)"; trap 'rm -rf -- "${d}"' EXIT
export HOME="${d}/home" XDG_DATA_HOME="${d}/home/.local/share" APPS_DIR="${d}/home/Apps"
mkdir -p "${HOME}"
ARCH="$(uname -m)"
A="${APPS_DIR}"
fails=0

ok() { echo "ok   $*"; }
bad() { echo "FAIL $*"; fails=$((fails + 1)); [[ -n "${DEBUG:-}" ]] && { ls -la "${A}" "${A}/.old"; cat "${d}/out"; cat "${A}/.old/App.swap.json"; } || true; }
not() { ! "$@"; }
check() { local what="$1"; shift; if "$@"; then ok "${what}"; else bad "${what}"; fi; }
content() { tail -c 40 "$1" | tr -d '\0' | grep -oE 'build-[a-z0-9.]+' | tail -n1; }

# release <version> <true|false> [bad]: rel/<version>/{App-<version>-<arch>.AppImage,SHA256SUMS}
release() {
    local v="$1" dir="${d}/rel/$1" f
    mkdir -p "${dir}"
    f="${dir}/App-${v}-${ARCH}.AppImage"
    cp "$(type -P "$2")" "${f}"
    printf 'AI\002' | dd of="${f}" bs=1 seek=8 conv=notrunc status=none
    printf '\nbuild-%s\n' "${v}" >> "${f}"
    (cd "${dir}" && sha256sum "${f##*/}" > SHA256SUMS)
    [[ "${3:-}" == bad ]] && printf 'x' >> "${f}"
    return 0
}
run() { bash "${SCRIPT}" "$@" --app App >"${d}/out" 2>&1; }
inst() { local v="$1"; shift; run install --base "file://${d}/rel/${v}" "$@"; }
rec() { sed -n "s/^ *\"$1\": \"\\(.*\\)\",\\{0,1\\}\$/\\1/p" "${A}/.old/App.swap.json"; }
rejected() { awk '/"rejected": \[/ { on = 1; next } on && /^ *\]/ { exit } on' "${A}/.old/App.swap.json" | grep -q "\"$1\""; }
linked() { [[ "$(readlink "${A}/App.AppImage")" == "App-$1-${ARCH}.AppImage" ]]; }

for v in 1.0.0 1.1.0 1.2.0 1.3.0 1.4.0; do release "${v}" true; done
release 2.0.0 false
release 2.1.0 true bad

check "fresh install" inst 1.0.0
check "link to 1.0.0" linked 1.0.0
check "fake AppImage runs" "${A}/App.AppImage"
check "record pending" [ "$(rec state)" = pending ]

check "upgrade" inst 1.1.0
check "link to 1.1.0" linked 1.1.0
check "previous kept in .old" [ -f "${A}/.old/App-1.0.0-${ARCH}.AppImage" ]
check "record previous" [ "$(rec previous)" = "${A}/.old/App-1.0.0-${ARCH}.AppImage" ]
check "record restore" [ "$(rec restore)" = "${A}/App-1.0.0-${ARCH}.AppImage" ]
check "record versions" [ "$(rec from)-$(rec to)" = "1.0.0-1.1.0" ]
check "same version is up to date" inst 1.1.0
check "says up to date" grep -q "already up to date" "${d}/out"

check "rollback" run rollback
check "link back to 1.0.0" linked 1.0.0
check "1.0.0 back in place" [ "$(content "${A}/App.AppImage")" = build-1.0.0 ]
check "rejected build kept in .old" [ -f "${A}/.old/App-1.1.0-${ARCH}.AppImage" ]
check "record rolledBack" [ "$(rec state)" = rolledBack ]
check "1.1.0 rejected" rejected 1.1.0
check "second rollback refused" bash -c "! bash '${SCRIPT}' rollback --app App >/dev/null 2>&1"
check "rejected version refused" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/rel/1.1.0' >/dev/null 2>&1"
check "still 1.0.0" linked 1.0.0
check "--force installs a rejected version" inst 1.1.0 --force
check "link to 1.1.0 again" linked 1.1.0
check "no longer rejected" not rejected 1.1.0

check "checksum mismatch refused" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/rel/2.1.0' >/dev/null 2>&1"
check "nothing changed after mismatch" linked 1.1.0
check "no temp dir left" bash -c "! ls -d '${A}'/.App-update.* >/dev/null 2>&1"
check "failing self test refused" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/rel/2.0.0' --self-test >/dev/null 2>&1"
check "nothing changed after self test" linked 1.1.0

# fake systemctl: restart is logged; is-active answers the content of unit-state; with confirm, restart marks the
# record confirmed the way the app's confirmSwap() would
cat > "${d}/systemctl" <<EOF
#!/usr/bin/env bash
case "\$2" in
  restart) echo restart >> "${d}/restarts"
           [[ -f "${d}/confirm" ]] && sed -i 's/"state": "pending"/"state": "confirmed"/' "${A}/.old/App.swap.json"
           exit 0 ;;
  is-active) cat "${d}/unit-state" ;;
esac
EOF
chmod +x "${d}/systemctl"
export HX_SYSTEMCTL="${d}/systemctl"

echo failed > "${d}/unit-state"; : > "${d}/restarts"
check "failing unit is rolled back" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/rel/1.2.0' --unit app.service --timeout 3 >/dev/null 2>&1"
check "link back to 1.1.0" linked 1.1.0
check "unit restarted twice" [ "$(wc -l < "${d}/restarts")" = 2 ]
check "1.2.0 rejected" rejected 1.2.0

echo active > "${d}/unit-state"; touch "${d}/confirm"
check "confirmed unit keeps the swap" inst 1.3.0 --unit app.service --wait-confirm --timeout 10
check "link to 1.3.0" linked 1.3.0
check "record confirmed" [ "$(rec state)" = confirmed ]
rm -f "${d}/confirm"
check "unconfirmed unit is rolled back" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/rel/1.4.0' --unit app.service --wait-confirm --timeout 2 >/dev/null 2>&1"
check "link back to 1.3.0" linked 1.3.0
check "steady unit without confirm" inst 1.4.0 --force --unit app.service --timeout 10
check "link to 1.4.0" linked 1.4.0
unset HX_SYSTEMCTL

n="$(ls -1 "${A}/.old/"App-*-"${ARCH}".AppImage | wc -l)"
check "at most 3 builds kept in .old (${n})" [ "${n}" -le 3 ]
check "previous of the last swap kept" [ -f "$(rec previous)" ]
check "status" run status
check "status names the swap" grep -q "1.3.0 -> 1.4.0" "${d}/out"

# a plain file at the link's path (an older install script) is kept and replaced by the link
rm -rf "${A}"; mkdir -p "${A}"
cp "${d}/rel/1.0.0/App-1.0.0-${ARCH}.AppImage" "${A}/App.AppImage"
check "legacy install upgraded" inst 1.1.0
check "link to 1.1.0 over the plain file" linked 1.1.0
check "legacy file rolled back" run rollback
check "legacy build is live again" [ "$(content "${A}/App.AppImage")" = build-1.0.0 ]

# a record written by HxUpdater for a same-name install, with a .desktop entry to repoint
rm -rf "${A}"; mkdir -p "${A}/.old"
printf 'new build\n' > "${A}/App.AppImage"; printf 'old build\n' > "${A}/.old/App.AppImage"
printf '[Desktop Entry]\nExec=%s\n' "${A}/App.AppImage" > "${d}/app.desktop"
cat > "${A}/.old/App.swap.json" <<EOF
{
    "app": "App",
    "attempts": 2,
    "desktopFiles": [
        "${d}/app.desktop"
    ],
    "from": "0.9.0",
    "installed": "${A}/App.AppImage",
    "live": "${A}/App.AppImage",
    "previous": "${A}/.old/App.AppImage",
    "reason": "",
    "rejected": [
    ],
    "restore": "${A}/App.AppImage",
    "schema": 1,
    "state": "pending",
    "to": "1.0.0"
}
EOF
check "rollback of an HxUpdater record" run rollback
check "same-name file restored" [ "$(cat "${A}/App.AppImage")" = "old build" ]
check "desktop file still points at the path" grep -q "Exec=${A}/App.AppImage" "${d}/app.desktop"
check "desktop list carried over" grep -q "app.desktop" "${A}/.old/App.swap.json"
# versioned names without a link: the .desktop entry follows the file back
rm -rf "${A}"; mkdir -p "${A}/.old"
printf 'new\n' > "${A}/App-1.1.0.AppImage"; printf 'old\n' > "${A}/.old/App-1.0.0.AppImage"
printf '[Desktop Entry]\nExec=%s --hidden\n' "${A}/App-1.1.0.AppImage" > "${d}/app.desktop"
printf '{\n    "desktopFiles": [\n        "%s"\n    ],\n    "installed": "%s",\n    "live": "%s",\n    "previous": "%s",\n    "rejected": [\n    ],\n    "restore": "%s",\n    "schema": 1,\n    "state": "pending",\n    "to": "1.1.0"\n}\n' \
    "${d}/app.desktop" "${A}/App-1.1.0.AppImage" "${A}/App-1.1.0.AppImage" "${A}/.old/App-1.0.0.AppImage" "${A}/App-1.0.0.AppImage" \
    > "${A}/.old/App.swap.json"
check "rollback of a versioned HxUpdater record" run rollback
check "previous file back" [ "$(cat "${A}/App-1.0.0.AppImage")" = old ]
check "desktop entry repointed" grep -q "Exec=${A}/App-1.0.0.AppImage --hidden" "${d}/app.desktop"
printf '{\n    "schema": 2,\n    "state": "pending"\n}\n' > "${A}/.old/App.swap.json"
check "newer record not touched" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' rollback --app App >/dev/null 2>&1"
check "newer record unchanged" grep -q '"schema": 2' "${A}/.old/App.swap.json"

# --extract: builds unpacked under .App/<version>/ and started by the launcher .App/run, which follows the symlink.
# The fakes are scripts with the type 2 magic at offset 8 (run by the shell): --appimage-extract writes a
# squashfs-root whose AppRun says which unpacked build ran and the APPIMAGE it was given
xrelease() {
    local v="$1" dir="${d}/xrel/$1" f
    mkdir -p "${dir}"
    f="${dir}/App-${v}-${ARCH}.AppImage"
    printf ": 'xxxxxAI\002'\n" > "${f}"
    cat >> "${f}" <<EOF
case "\$1" in
--appimage-extract)
    mkdir -p squashfs-root/usr/share/applications
    printf '#!/bin/sh\n[ "\$1" = --self-test ] && exit %s\necho "unpacked-${v} \$APPIMAGE"\n' > squashfs-root/AppRun
    chmod +x squashfs-root/AppRun
    printf '[Desktop Entry]\nName=App\nExec=app %%%%f\n' > squashfs-root/usr/share/applications/app.desktop ;;
*) echo "appimage-${v}" ;;
esac
EOF
    sed -i "s/exit %s/exit ${2:-0}/" "${f}"
    (cd "${dir}" && sha256sum "${f##*/}" > SHA256SUMS)
}
xinst() { local v="$1"; shift; run install --base "file://${d}/xrel/${v}" --extract "$@"; }
X="${A}/.App"
launch() { "${X}/run" 2>/dev/null; }
for v in 3.0.0 3.1.0 3.2.0; do xrelease "${v}"; done
xrelease 3.9.0 1
rm -rf "${A}" "${XDG_DATA_HOME}"; mkdir -p "${A}"
check "extract: fresh install" xinst 3.0.0 --self-test --desktop
check "extract: unpacked" [ -x "${X}/3.0.0/AppRun" ]
check "extract: launcher starts the unpacked build" [ "$(launch)" = "unpacked-3.0.0 ${A}/App-3.0.0-${ARCH}.AppImage" ]
check "extract: menu entry starts the launcher" grep -qx "Exec=${X}/run %f" "${XDG_DATA_HOME}/applications/app.desktop"
check "extract: the symlink is still the AppImage" [ "$("${A}/App.AppImage")" = appimage-3.0.0 ]
check "extract: no temp dir left" bash -c "! ls -d '${X}'/.unpack.* >/dev/null 2>&1"
check "extract: upgrade" xinst 3.1.0 --self-test
check "extract: launcher follows the upgrade" [ "$(launch)" = "unpacked-3.1.0 ${A}/App-3.1.0-${ARCH}.AppImage" ]
check "extract: previous build stays unpacked" [ -x "${X}/3.0.0/AppRun" ]
check "extract: failing self test refused" bash -c "! APPS_DIR='${A}' bash '${SCRIPT}' install --app App --base 'file://${d}/xrel/3.9.0' --extract --self-test >/dev/null 2>&1"
check "extract: failed build not left unpacked" [ ! -e "${X}/3.9.0" ]
check "extract: still 3.1.0" [ "$(launch)" = "unpacked-3.1.0 ${A}/App-3.1.0-${ARCH}.AppImage" ]
check "extract: second upgrade" xinst 3.2.0
check "extract: builds older than previous pruned" [ ! -e "${X}/3.0.0" ]
check "extract: previous kept" [ -x "${X}/3.1.0/AppRun" ]
check "extract: status names the unpacked build" bash -c "APPS_DIR='${A}' bash '${SCRIPT}' status --app App | grep -qF '${X}/3.2.0 (unpacked)'"
check "extract: rollback" run rollback
check "extract: launcher starts the previous build unpacked" [ "$(launch)" = "unpacked-3.1.0 ${A}/App-3.1.0-${ARCH}.AppImage" ]
rm -rf "${X}/3.1.0"
check "extract: no copy starts the AppImage" [ "$(launch)" = appimage-3.1.0 ]
for _ in $(seq 50); do [ -x "${X}/3.1.0/AppRun" ] && break; sleep 0.1; done
check "extract: and unpacks it for the next start" [ "$(launch)" = "unpacked-3.1.0 ${A}/App-3.1.0-${ARCH}.AppImage" ]
check "extract: a build that does not unpack is installed" run install --base "file://${d}/rel/1.0.0" --extract
check "extract: and started as AppImage" "${X}/run"
check "extract: nothing left unpacked for it" [ ! -e "${X}/1.0.0" ]
check "extract: an install without --extract leaves the launcher" inst 1.1.0 --force
check "extract: launcher starts a build without a copy as AppImage" "${X}/run"
sleep 0.5

echo "${fails} failed"
[[ ${fails} == 0 ]]
