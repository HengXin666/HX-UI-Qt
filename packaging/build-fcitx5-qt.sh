#!/usr/bin/env bash
# Builds fcitx5-qt's Qt 6 platform input context plugin (libfcitx5platforminputcontextplugin.so) from the release
# tarball against the Qt that will be bundled, into PREFIX/plugins/platforminputcontexts. It is the AppImage's
# fallback input method: hxui-gallery asks Qt for QT_IM_MODULES="wayland;fcitx" on Wayland (gallery/imenv.h), so the
# compositor's text-input-v3 is used first and this plugin (fcitx5 over D-Bus) only when text-input is missing.
# Built here rather than taken from ubuntu's fcitx5-frontend-qt6: that one is built against Qt 6.4 and uses Qt's
# private API, and links libxcb. This build is ENABLE_X11=OFF (no X11) and BUILD_ONLY_PLUGIN=ON (no
# libFcitx5Qt6* to bundle, no fcitx5 utils).
#
# Usage: packaging/build-fcitx5-qt.sh PREFIX
# Environment: QMAKE / QT_ROOT_DIR (the Qt to build against), ECM_PREFIX (an install of extra-cmake-modules
#   when CMake does not find one), FCITX_WORK (download+build dir, default PREFIX/../fcitx-work)
set -euo pipefail

FCITX5_QT_VERSION=5.1.17
FCITX5_QT_SHA256=6c919e9e5a4c5525aaf11727bfb37cb92b3107a8a880f3e331443816806c54f9

PREFIX="${1:?usage: build-fcitx5-qt.sh PREFIX}"
mkdir -p "${PREFIX}"
PREFIX="$(cd -- "${PREFIX}" && pwd)"
WORK="${FCITX_WORK:-$(dirname -- "${PREFIX}")/fcitx-work}"
mkdir -p "${WORK}"

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }
die() { echo "error: $*" >&2; exit 1; }

find_qmake() {
    if [[ -n "${QMAKE:-}" ]]; then printf '%s' "${QMAKE}"; return; fi
    if [[ -n "${QT_ROOT_DIR:-}" && -x "${QT_ROOT_DIR}/bin/qmake" ]]; then printf '%s' "${QT_ROOT_DIR}/bin/qmake"; return; fi
    command -v qmake6 || command -v qmake || die "no qmake found; set QMAKE or QT_ROOT_DIR"
}

qmake="$(find_qmake)"
qt_prefix="$("${qmake}" -query QT_INSTALL_PREFIX)"
log "fcitx5-qt ${FCITX5_QT_VERSION} plugin against Qt $("${qmake}" -query QT_VERSION) -> ${PREFIX}"

tarball="${WORK}/fcitx5-qt-${FCITX5_QT_VERSION}.tar.gz"
if [[ ! -f "${tarball}" ]] || ! echo "${FCITX5_QT_SHA256}  ${tarball}" | sha256sum -c --status; then
    log "download fcitx5-qt ${FCITX5_QT_VERSION}"
    curl --fail --silent --show-error --location --retry 3 --output "${tarball}.tmp" \
        "https://github.com/fcitx/fcitx5-qt/archive/refs/tags/${FCITX5_QT_VERSION}.tar.gz"
    mv "${tarball}.tmp" "${tarball}"
fi
echo "${FCITX5_QT_SHA256}  ${tarball}" | sha256sum -c --quiet || die "sha256 mismatch for fcitx5-qt ${FCITX5_QT_VERSION}"
src="${WORK}/fcitx5-qt-${FCITX5_QT_VERSION}"
[[ -d "${src}" ]] || tar -C "${WORK}" -xzf "${tarball}"

cmake -S "${src}" -B "${WORK}/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="${qt_prefix}${ECM_PREFIX:+;${ECM_PREFIX}}" \
    -DENABLE_QT4=OFF -DENABLE_QT5=OFF -DENABLE_QT6=ON -DENABLE_X11=OFF -DBUILD_ONLY_PLUGIN=ON \
    -DBUILD_TESTING=OFF -DCMAKE_INSTALL_QT6PLUGINDIR="${PREFIX}/plugins"
cmake --build "${WORK}/build" --target fcitx5platforminputcontextplugin-qt6
plugin="$(find "${WORK}/build" -name libfcitx5platforminputcontextplugin.so -print -quit)"
[[ -n "${plugin}" ]] || die "libfcitx5platforminputcontextplugin.so was not built"
mkdir -p "${PREFIX}/plugins/platforminputcontexts"
cp -L "${plugin}" "${PREFIX}/plugins/platforminputcontexts/"
# direct dependencies only (a system libQt6Gui may pull X11 in itself; the bundled Qt's Gui does not need it)
if readelf -d "${PREFIX}/plugins/platforminputcontexts/libfcitx5platforminputcontextplugin.so" | grep NEEDED | grep -qE 'lib(xcb|X11)'; then
    die "the fcitx5 plugin links X11/xcb"
fi
log "fcitx5 plugin in ${PREFIX}/plugins/platforminputcontexts"
