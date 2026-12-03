#!/usr/bin/env bash
# Copy the shared libraries that PySide6 needs but that are not guaranteed on a
# desktop Linux system into the AppDir.
#
# Libraries tied to the host graphics stack, the C runtime or the core X11 and
# font libraries are excluded, following the AppImage excludelist. Everything
# else (xcb-util, xkbcommon, GLib...) is bundled from the manylinux_2_28
# build image so that the AppImage runs on any glibc >= 2.28 distribution.
#
# Usage: bundle_libs.sh <AppDir> <python-version>
set -euo pipefail

APPDIR="$1"
PYTHON_VERSION="$2"
LIB_DIR="${APPDIR}/usr/lib"
QT_DIR="${APPDIR}/opt/python${PYTHON_VERSION}/lib/python${PYTHON_VERSION}/site-packages/PySide6/Qt"

EXCLUDE_REGEX='^(ld-linux.*|libc|libm|libdl|librt|libpthread|libresolv|libutil|libgcc_s|libstdc\+\+|libGL|libGLX|libGLdispatch|libEGL|libOpenGL|libGLES.*|libdrm|libgbm|libvulkan|libX11|libX11-xcb|libxcb|libfontconfig|libfreetype|libharfbuzz|libexpat|libz|libuuid|libwayland-.*|libasound|libpulse.*|libdbus-1|libsystemd|libudev|libselinux|libmount|libblkid)\.so'

dnf install -y -q epel-release >/dev/null 2>&1 || true
dnf install -y -q \
    xcb-util xcb-util-cursor xcb-util-image xcb-util-keysyms xcb-util-renderutil xcb-util-wm \
    libxkbcommon libxkbcommon-x11 libxcb glib2 libX11 libX11-xcb mesa-libGL mesa-libEGL \
    fontconfig freetype dbus-libs >/dev/null

mkdir -p "${LIB_DIR}"

declare -A SEEN=()
TARGETS=(
    "${QT_DIR}/plugins/platforms/libqxcb.so"
    "${QT_DIR}/lib/libQt6XcbQpa.so.6"
    "${QT_DIR}/lib/libQt6Core.so.6"
    "${QT_DIR}/lib/libQt6Gui.so.6"
    "${QT_DIR}/lib/libQt6Widgets.so.6"
)
for plugin in "${QT_DIR}"/plugins/xcbglintegrations/*.so "${QT_DIR}"/../Qt{Core,Gui,Widgets}.abi3.so; do
    TARGETS+=("${plugin}")
done

export LD_LIBRARY_PATH="${QT_DIR}/lib:${LIB_DIR}"
for target in "${TARGETS[@]}"; do
    [ -f "${target}" ] || continue
    while read -r name path; do
        [ -n "${path}" ] || continue
        case "${path}" in "${APPDIR}"/*) continue ;; esac
        [[ "${name}" =~ ${EXCLUDE_REGEX} ]] && continue
        [ -n "${SEEN[${name}]:-}" ] && continue
        SEEN[${name}]=1
        cp -L "${path}" "${LIB_DIR}/${name}"
        echo "Bundled ${name}"
    done < <(ldd "${target}" | awk '/=> \// {print $1, $3}')
done
unset LD_LIBRARY_PATH

# Use RPATH instead of LD_LIBRARY_PATH so the bundled libraries do not leak
# into processes started by the toolkit, such as AEDT.
for lib in "${LIB_DIR}"/*.so*; do
    patchelf --set-rpath '$ORIGIN' "${lib}"
done
for target in "${TARGETS[@]}"; do
    [ -f "${target}" ] || continue
    rel="$(realpath --relative-to="$(dirname "${target}")" "${LIB_DIR}")"
    patchelf --add-rpath "\$ORIGIN/${rel}" "${target}"
done

# Fail when a dependency is neither bundled nor in the excludelist.
missing="$(for target in "${TARGETS[@]}"; do ldd "${target}"; done | awk '/not found/ {print $1}' | sort -u)"
if [ -n "${missing}" ]; then
    echo "Unresolved libraries: ${missing}" >&2
    exit 1
fi
