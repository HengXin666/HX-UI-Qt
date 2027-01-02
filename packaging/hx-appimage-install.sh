#!/usr/bin/env bash
# hx-appimage-install.sh: install, update and roll back an HX AppImage app from its GitHub Release; nothing is built.
#   APPS_DIR/<App>-<ver>-<arch>.AppImage     the release, checked against its SHA256SUMS (type 2 AppImage only)
#   APPS_DIR/<App>.AppImage                  symlink to it, switched with a single rename
#   APPS_DIR/.old/<App>-<ver>-<arch>.AppImage  the builds it replaced, the newest 3 per app kept
#   APPS_DIR/.old/<App>.swap.json            swap record (HX-UI-Qt src/cpp/update/swap_guard.h): the new build confirms
#                                            itself, or it is rolled back and its version is not installed again
#   APPS_DIR/.<App>/run, APPS_DIR/.<App>/<ver>/  with --extract: the launcher and the extracted builds it starts
# A running instance keeps its file open and is not disturbed unless --unit names its systemd --user unit.
# Usage:
#   hx-appimage-install.sh install  --app NAME (--repo OWNER/REPO [--tag TAG] | --base URL) [options]
#   hx-appimage-install.sh check    --app NAME (--repo OWNER/REPO [--tag TAG] | --base URL)
#   hx-appimage-install.sh rollback --app NAME [--unit UNIT]
#   hx-appimage-install.sh status   --app NAME
# Options:
#   --base URL      release download directory holding SHA256SUMS and the AppImage (file:// works); default
#                   https://github.com/OWNER/REPO/releases/download/TAG, TAG the latest release when not given
#   --self-test     run "<new> --self-test" offscreen first; a failure changes nothing
#   --unit UNIT     restart that unit after switching and wait --timeout seconds (default 60) for it to stay active,
#                   with --wait-confirm also for the app to confirm the swap; else roll back and restart it again
#   --desktop       install the AppImage's .desktop entry and icons, Exec= the symlink (the launcher with --extract)
#   --extract       also unpack the build to APPS_DIR/.<App>/<ver>/ and start it from there through the launcher
#                   APPS_DIR/.<App>/run, with no squashfs mount per start (a build that does not unpack is
#                   installed and started as an AppImage); the launcher follows the symlink, so a
#                   rollback needs nothing more, and starts the AppImage itself (unpacking it in the background)
#                   when the build it points at has no unpacked copy. Unpacked builds other than the live one and
#                   the swap record's previous one are removed unless a process runs from them
#   --force         install even when that version is installed already or was rolled back before
# Environment: APPS_DIR (default ~/Apps), HX_SYSTEMCTL (default systemctl)
set -euo pipefail

cmd="${1:-}"; [[ $# -gt 0 ]] && shift
APP="" REPO="" TAG="" BASE="" UNIT="" TIMEOUT=60 SELFTEST=0 CONFIRM=0 DESKTOP=0 FORCE=0 EXTRACT=0
ARCH="$(uname -m)"
APPS_DIR="${APPS_DIR:-${HOME}/Apps}"
SYSTEMCTL="${HX_SYSTEMCTL:-systemctl}"
KEEP_OLD=3
STEADY=5

log() { printf '==> %s\n' "$*"; }
die() { echo "error: $*" >&2; exit 1; }

while (($#)); do
    case "$1" in
        --app) APP="${2:?}"; shift ;;
        --repo) REPO="${2:?}"; shift ;;
        --tag) TAG="${2:?}"; shift ;;
        --base) BASE="${2:?}"; shift ;;
        --unit) UNIT="${2:?}"; shift ;;
        --timeout) TIMEOUT="${2:?}"; shift ;;
        --arch) ARCH="${2:?}"; shift ;;
        --self-test) SELFTEST=1 ;;
        --wait-confirm) CONFIRM=1 ;;
        --desktop) DESKTOP=1 ;;
        --extract) EXTRACT=1 ;;
        --force) FORCE=1 ;;
        *) die "unknown argument $1 (see the header of $0)" ;;
    esac
    shift
done
[[ -n "${APP}" ]] || die "--app is required"
LINK="${APPS_DIR}/${APP}.AppImage"
OLD="${APPS_DIR}/.old"
REC="${OLD}/${APP}.swap.json"
XDIR="${APPS_DIR}/.${APP}"
RUN="${XDIR}/run"

# --- swap record: the indented JSON QJsonDocument writes, one key per line ---
jesc() { local s="${1//\\/\\\\}"; printf '%s' "${s//\"/\\\"}"; }
rec_get() { [[ -f "${REC}" ]] && sed -n "s/^ *\"$1\": \"\\(.*\\)\",\\{0,1\\}\$/\\1/p" "${REC}" | head -n1 | sed 's/\\"/"/g; s/\\\\/\\/g' || true; }
rec_list() {
    [[ -f "${REC}" ]] || return 0
    awk -v k="\"$1\": [" 'index($0, k) { if (index($0, "]")) exit; on = 1; next } on && /^ *\]/ { exit } on { print }' "${REC}" |
        sed -n 's/^ *"\(.*\)",\{0,1\}$/\1/p' | sed 's/\\"/"/g; s/\\\\/\\/g'
}
json_list() {
    local sep="" v
    printf '['
    for v in "$@"; do printf '%s\n        "%s"' "${sep}" "$(jesc "${v}")"; sep=","; done
    printf '\n    ]'
}
# write_record live installed previous restore from to state reason; rejected from the array REJECTED
write_record() {
    local tmp="${REC}.tmp" desktops=()
    mapfile -t desktops < <(rec_list desktopFiles)
    {
        printf '{\n    "schema": 1,\n    "app": "%s",\n' "$(jesc "${APP}")"
        printf '    "live": "%s",\n    "installed": "%s",\n' "$(jesc "$1")" "$(jesc "$2")"
        printf '    "previous": "%s",\n    "restore": "%s",\n' "$(jesc "$3")" "$(jesc "$4")"
        printf '    "from": "%s",\n    "to": "%s",\n    "state": "%s",\n    "attempts": 0,\n' "$(jesc "$5")" "$(jesc "$6")" "$7"
        printf '    "desktopFiles": %s,\n' "$(json_list "${desktops[@]}")"
        printf '    "rejected": %s,\n' "$(json_list "${REJECTED[@]}")"
        printf '    "reason": "%s"\n}\n' "$(jesc "$8")"
    } > "${tmp}"
    mv -f -- "${tmp}" "${REC}"
}
record_newer() { [[ -f "${REC}" ]] && ! grep -q '^ *"schema": 1,\{0,1\}$' "${REC}"; }

is_appimage() { [[ "$(od -An -c -j8 -N3 "$1" | tr -d ' ')" == 'AI002' ]]; }
version_of() { local n="${1##*/}"; n="${n#"${APP}"-}"; printf '%s' "${n%-"${ARCH}".AppImage}"; }
installed_version() {
    if [[ -L "${LINK}" ]]; then version_of "$(readlink -- "${LINK}")"
    elif [[ -e "${LINK}" ]]; then echo "(an install without a version)"; fi
}

# point the symlink at a file in APPS_DIR with one rename
point_link() { ln -sfn -- "${1##*/}" "${LINK}.new" && mv -fT -- "${LINK}.new" "${LINK}"; }

rollback() {
    [[ -f "${REC}" ]] || die "no swap record ${REC}"
    record_newer && die "${REC} was written by a newer build; not touched"
    [[ "$(rec_get state)" != rolledBack ]] || die "already rolled back to $(rec_get from)"
    local live installed previous restore to reason="${1:-rolled back by hand}" f
    live="$(rec_get live)" installed="$(rec_get installed)" previous="$(rec_get previous)"
    restore="$(rec_get restore)" to="$(rec_get to)"
    [[ -n "${restore}" ]] || restore="${installed}"
    [[ -f "${previous}" ]] || die "previous build ${previous} is missing"
    if [[ "${restore}" == "${installed}" ]]; then
        ln -f -- "${previous}" "${restore}.rollback" 2>/dev/null || cp -p -- "${previous}" "${restore}.rollback"
        mv -f -- "${restore}.rollback" "${restore}"
    else
        mv -f -- "${previous}" "${restore}"
        if [[ -f "${installed}" ]]; then
            mv -f -- "${installed}" "${OLD}/${installed##*/}"
            previous="${OLD}/${installed##*/}"
        fi
    fi
    if [[ -L "${live}" && "${live}" != "${restore}" ]]; then
        ln -sfn -- "$([[ "${live%/*}" == "${restore%/*}" ]] && echo "${restore##*/}" || echo "${restore}")" "${live}.new"
        mv -fT -- "${live}.new" "${live}"
    fi
    while IFS= read -r f; do
        if [[ "${installed}" != "${restore}" && -f "${f}" ]] && grep -qF -- "${installed}" "${f}"; then
            awk -v a="${installed}" -v b="${restore}" '{
                out = ""; while ((i = index($0, a)) > 0) { out = out substr($0, 1, i - 1) b; $0 = substr($0, i + length(a)) }
                print out $0 }' "${f}" > "${f}.new"
            mv -f -- "${f}.new" "${f}"
        fi
    done < <(rec_list desktopFiles)
    mapfile -t REJECTED < <(rec_list rejected)
    [[ " ${REJECTED[*]} " == *" ${to} "* ]] || REJECTED+=("${to}")
    write_record "${live}" "${installed}" "${previous}" "${restore}" "$(rec_get from)" "${to}" rolledBack "${reason}"
    log "rolled back to ${restore##*/} (${to} rejected: ${reason})"
}

# restart UNIT and judge it; a worse result rolls back and restarts the old build
watch_unit() {
    log "restart ${UNIT}"
    local ok=0 steady=0 i st
    if "${SYSTEMCTL}" --user restart "${UNIT}"; then
        for ((i = 0; i < TIMEOUT; i++)); do
            sleep 1
            st="$("${SYSTEMCTL}" --user is-active "${UNIT}" 2>/dev/null || true)"
            [[ "${st}" == failed ]] && break
            if [[ "${st}" == active ]]; then steady=$((steady + 1)); else steady=0; fi
            if ((CONFIRM)); then
                [[ "$(rec_get state)" == confirmed && "${st}" == active ]] && { ok=1; break; }
            elif ((steady >= STEADY)); then ok=1; break; fi
        done
    fi
    ((ok)) && { log "${UNIT} is up on the new build"; return 0; }
    rollback "${UNIT} did not come up on $(rec_get to)$( ((CONFIRM)) && echo ' (no confirm)')"
    "${SYSTEMCTL}" --user restart "${UNIT}" || true
    die "${UNIT} failed on the new build; rolled back and restarted"
}

# The launcher of --extract. HX_APPIMAGE_PREPARE=<AppImage> makes it unpack that build (when not unpacked yet) and
# remove the unpacked builds nothing needs, instead of starting the app
write_launcher() {
    mkdir -p "${XDIR}"
    {
        printf '#!/usr/bin/env bash\n'
        printf '# Written by hx-appimage-install.sh --extract: starts the %s build %s points at from its\n' "${APP}" "${LINK}"
        printf '# unpacked copy in %s/<version>/, with the variables the AppImage runtime sets, so the app (swap\n' "${XDIR}"
        printf '# guard, updater) sees its AppImage. With no copy it starts the AppImage and unpacks it in the background\n'
        printf 'app=%q arch=%q link=%q xdir=%q\n' "${APP}" "${ARCH}" "${LINK}" "${XDIR}"
        cat <<'EOF'
rec="${link%/*}/.old/${app}.swap.json"
version_of() { local n="${1##*/}"; n="${n#"${app}"-}"; n="${n%-"${arch}".AppImage}"; [[ "${n}" != "${1##*/}" ]] && printf '%s' "${n}"; }
# unpack <AppImage>: to xdir/<version> through a temporary directory, so a copy there is always whole
unpack() {
    local v t s=0
    v="$(version_of "$1")" || return 1
    [[ -x "${xdir}/${v}/AppRun" ]] && return 0
    t="$(mktemp -d "${xdir}/.unpack.XXXXXX")" || return 1
    if (cd "${t}" && nice -n 19 "$1" --appimage-extract >/dev/null 2>&1) && [[ -x "${t}/squashfs-root/AppRun" ]]; then
        [[ -e "${xdir}/${v}" && ! -x "${xdir}/${v}/AppRun" ]] && rm -rf -- "${xdir:?}/${v}"
        mv -T -- "${t}/squashfs-root" "${xdir}/${v}" 2>/dev/null || [[ -x "${xdir}/${v}/AppRun" ]] || s=1
    else
        s=1
    fi
    rm -rf -- "${t}"
    return "${s}"
}
# prune <version>: unpacked builds other than it, the live one and the swap record's previous one, not in use
prune() {
    local keep used d
    keep=" $1 $(version_of "$(readlink -f -- "${link}")") "
    [[ -f "${rec}" ]] && keep+="$(version_of "$(sed -n 's/^ *"previous": "\(.*\)",\{0,1\}$/\1/p' "${rec}" | head -n1)") "
    used="$(ls -l /proc/[0-9]*/exe 2>/dev/null | sed -n 's/.* -> //p')"
    for d in "${xdir}"/*/; do
        d="${d%/}"
        [[ -d "${d}" && "${keep}" != *" ${d##*/} "* ]] || continue
        grep -qF -- "${d}/" <<<"${used}" || rm -rf -- "${d}"
    done
    find "${xdir}" -maxdepth 1 -name '.unpack.*' -mmin +60 -exec rm -rf -- {} + 2>/dev/null || true
}
if [[ -n "${HX_APPIMAGE_PREPARE:-}" ]]; then
    unpack "${HX_APPIMAGE_PREPARE}" || exit 1
    prune "$(version_of "${HX_APPIMAGE_PREPARE}")"
    exit 0
fi
img="$(readlink -f -- "${link}")"
v="$(version_of "${img}")" || exec "${link}" "$@"
if [[ -x "${xdir}/${v}/AppRun" ]]; then
    export APPIMAGE="${img}" APPDIR="${xdir}/${v}" ARGV0="${link}" OWD="${PWD}"
    exec "${xdir}/${v}/AppRun" "$@"
fi
(HX_APPIMAGE_PREPARE="${img}" exec setsid "$0" </dev/null >/dev/null 2>&1 &)
exec "${link}" "$@"
EOF
    } > "${RUN}.new"
    chmod 0755 "${RUN}.new"
    mv -f -- "${RUN}.new" "${RUN}"
}

install_desktop() {
    local tmp="$1" target="$2" entry apps data="${XDG_DATA_HOME:-${HOME}/.local/share}" exe="${LINK}"
    ((EXTRACT)) && exe="${RUN}"
    (cd "${tmp}" && "${target}" --appimage-extract 'usr/share/applications/*' >/dev/null 2>&1 &&
        "${target}" --appimage-extract 'usr/share/icons/*' >/dev/null 2>&1) || true
    entry="$(ls -1 "${tmp}"/squashfs-root/usr/share/applications/*.desktop 2>/dev/null | head -n1 || true)"
    [[ -n "${entry}" ]] || { echo "warning: no desktop entry inside ${target##*/}" >&2; return 0; }
    apps="${data}/applications"
    mkdir -p "${apps}"
    awk -v dest="${exe}" '/^Exec=/ { print "Exec=" dest " %f"; next } /^TryExec=/ { print "TryExec=" dest; next }
        /^X-AppImage-/ { next } { print }' "${entry}" > "${apps}/${entry##*/}.new"
    mv -f -- "${apps}/${entry##*/}.new" "${apps}/${entry##*/}"
    if [[ -d "${tmp}/squashfs-root/usr/share/icons" ]]; then
        mkdir -p "${data}/icons" && cp -Rf -- "${tmp}/squashfs-root/usr/share/icons/." "${data}/icons/"
    fi
    if command -v update-desktop-database >/dev/null; then update-desktop-database -q "${apps}" || true; fi
    log "menu entry ${apps}/${entry##*/} -> Exec=${exe}"
}

prune_old() {
    local keep="$1" n=0 f
    while IFS= read -r f; do
        [[ "${f}" == "${keep}" ]] && continue
        n=$((n + 1))
        if ((n >= KEEP_OLD)); then rm -f -- "${f}"; fi
    done < <(ls -1t -- "${OLD}/${APP}"-*-"${ARCH}".AppImage 2>/dev/null || true)
}

case "${cmd}" in
    rollback)
        mkdir -p "${OLD}"; exec 9>"${OLD}/.${APP}.lock"; command -v flock >/dev/null && { flock -n 9 || die "another update of ${APP} is running"; }
        rollback "rolled back by hand"
        if [[ -n "${UNIT}" ]]; then "${SYSTEMCTL}" --user restart "${UNIT}"; fi
        exit 0 ;;
    status)
        echo "installed: $(installed_version)"
        if [[ -x "${RUN}" ]]; then
            v="$(installed_version)"
            [[ -x "${XDIR}/${v}/AppRun" ]] && echo "starts:    ${XDIR}/${v} (unpacked)" ||
                echo "starts:    ${LINK} (not unpacked yet)"
        fi
        [[ -f "${REC}" ]] && echo "last swap: $(rec_get from) -> $(rec_get to), $(rec_get state) $(rec_get reason)" &&
            echo "rejected:  $(rec_list rejected | tr '\n' ' ')"
        exit 0 ;;
    install | check) ;;
    *) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac

for c in curl sha256sum; do command -v "${c}" >/dev/null || die "${c} not found"; done
if [[ -z "${BASE}" ]]; then
    [[ -n "${REPO}" ]] || die "--repo or --base is required"
    if [[ -z "${TAG}" ]]; then
        TAG="$(curl -fsSL --retry 3 -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest")" ||
            die "no release in ${REPO}"
        [[ "${TAG}" == */releases/tag/* ]] || die "${REPO} has no latest release"
        TAG="${TAG##*/releases/tag/}"
    fi
    BASE="https://github.com/${REPO}/releases/download/${TAG}"
fi
sums="$(curl -fsSL --retry 3 "${BASE}/SHA256SUMS")" || die "no SHA256SUMS at ${BASE}"
name="$(grep -oE "${APP//./\\.}-[^ /*]+-${ARCH}\.AppImage\$" <<<"${sums}" | head -n1 || true)"
[[ -n "${name}" ]] || die "SHA256SUMS at ${BASE} lists no ${APP} ${ARCH} AppImage"
version="$(version_of "${name}")"
target="${APPS_DIR}/${name}"
installed="$(installed_version)"
echo "installed: ${installed:-none}"
echo "release:   ${version}  (${BASE})"
[[ "${cmd}" == check ]] && exit 0
if [[ "${installed}" == "${version}" && -f "${target}" && ${FORCE} == 0 ]]; then echo "already up to date"; exit 0; fi
if [[ ${FORCE} == 0 ]] && rec_list rejected | grep -qxF -- "${version}"; then
    die "${version} was rolled back before ($(rec_get reason)); --force installs it anyway"
fi
record_newer && die "${REC} was written by a newer build; not touched"

mkdir -p "${APPS_DIR}" "${OLD}"
exec 9>"${OLD}/.${APP}.lock"
command -v flock >/dev/null && { flock -n 9 || die "another update of ${APP} is running"; }
tmp="$(mktemp -d "${APPS_DIR}/.${APP}-update.XXXXXX")"
trap 'rm -rf -- "${tmp}"' EXIT
trap 'exit 130' INT TERM

log "download ${name}"
curl -fL --retry 3 -sS -o "${tmp}/${name}" "${BASE}/${name}"
grep -E " \*?${name//./\\.}\$" <<<"${sums}" > "${tmp}/expected" || die "SHA256SUMS does not list ${name}"
(cd "${tmp}" && sha256sum -c --quiet expected) || die "${name} does not match SHA256SUMS; nothing changed"
is_appimage "${tmp}/${name}" || die "${name} is not a type 2 AppImage; nothing changed"
chmod 0755 "${tmp}/${name}"
# --extract: unpack before the self test, which then runs the copy the launcher starts
exe="${tmp}/${name}"
if ((EXTRACT)); then
    write_launcher
    if HX_APPIMAGE_PREPARE="${tmp}/${name}" "${RUN}"; then
        exe="${XDIR}/${version}/AppRun"
        log "unpacked to ${XDIR}/${version}"
    else
        echo "warning: could not unpack ${name}; it starts as an AppImage" >&2
    fi
fi
if ((SELFTEST)); then
    if ! QT_QPA_PLATFORM=offscreen timeout 120 "${exe}" --self-test >/dev/null 2>&1; then
        ((EXTRACT)) && [[ "${version}" != "${installed}" ]] && rm -rf -- "${XDIR:?}/${version}"
        die "${name} failed its self test; nothing changed"
    fi
    log "self test ok"
fi

# previous: what the link points at now, or a plain file left at the link's path by an older install
previous="" restore="" from=""
if [[ -L "${LINK}" ]]; then
    restore="$(readlink -- "${LINK}")"; [[ "${restore}" == /* ]] || restore="${APPS_DIR}/${restore}"
    from="${installed}"
elif [[ -f "${LINK}" ]]; then
    previous="${OLD}/${APP}-legacy-$(date +%Y%m%d-%H%M%S).AppImage"
    ln -f -- "${LINK}" "${previous}" 2>/dev/null || cp -p -- "${LINK}" "${previous}"
    restore="${APPS_DIR}/${previous##*/}"
fi
if [[ -n "${restore}" && "${restore}" == "${target}" ]]; then
    previous="${OLD}/${name}"            # --force over the same version: keep a hard link, then replace
    ln -f -- "${target}" "${previous}"
fi
mv -f -- "${tmp}/${name}" "${target}"
point_link "${target}"
if [[ -n "${restore}" && -z "${previous}" && -f "${restore}" ]]; then
    previous="${OLD}/${restore##*/}"
    mv -f -- "${restore}" "${previous}"
fi
log "${LINK} -> ${name}"
mapfile -t REJECTED < <(rec_list rejected | grep -vxF -- "${version}" || true)
write_record "${LINK}" "${target}" "${previous}" "${restore}" "${from}" "${version}" pending ""
for f in "${APPS_DIR}/${APP}"-*-"${ARCH}".AppImage; do
    if [[ -f "${f}" && "${f}" != "${target}" ]]; then mv -f -- "${f}" "${OLD}/"; fi
done
prune_old "${previous}"
if ((EXTRACT)); then HX_APPIMAGE_PREPARE="${target}" "${RUN}" || true; fi
if ((DESKTOP)); then install_desktop "${tmp}" "${target}"; fi
if [[ -n "${UNIT}" ]]; then watch_unit; fi
echo "installed ${APP} ${version}${installed:+ (was ${installed}; back with: $0 rollback --app ${APP})}"
