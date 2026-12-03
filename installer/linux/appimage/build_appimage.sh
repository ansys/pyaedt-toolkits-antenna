#!/usr/bin/env bash
# Build a portable Antenna Toolkit AppImage.
#
# The AppImage bundles a relocatable CPython (python-appimage, manylinux_2_28)
# and uses the static uruntime AppImage runtime. uruntime ships its own
# squashfuse, so libfuse2 is not required on the target system. When FUSE is
# unavailable it falls back to user namespaces and then to extract-and-run.
# prune_appdir.sh drops the dependencies that the toolkit never loads.
#
# Run it inside the quay.io/pypa/manylinux_2_28_x86_64 image so that every
# bundled library works on glibc 2.28 and later (RHEL/Rocky 8, Ubuntu 20.04+,
# Debian 11+, openSUSE Leap 15.4+):
#
#   docker run --rm -v "$PWD:/src" -w /src quay.io/pypa/manylinux_2_28_x86_64 \
#       installer/linux/appimage/build_appimage.sh dist
#
# Usage: installer/linux/appimage/build_appimage.sh [OUTPUT_DIR]
set -euo pipefail

if ! command -v dnf >/dev/null || ! command -v patchelf >/dev/null; then
    echo "Run this script inside the quay.io/pypa/manylinux_2_28_x86_64 image." >&2
    exit 1
fi

PYTHON_VERSION="${PYTHON_VERSION:-3.14}"
PYTHON_PATCH="${PYTHON_PATCH:-3.14.9}"
PYTHON_TAG="${PYTHON_TAG:-cp314-cp314}"
PLATFORM_TAG="${PLATFORM_TAG:-manylinux_2_28}"
URUNTIME_VERSION="${URUNTIME_VERSION:-v0.8.5}"
APP_ID="${APP_ID:-antenna_toolkit}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SCRIPT_DIR="${ROOT_DIR}/installer/linux/appimage"
OUTPUT_DIR="${1:-${ROOT_DIR}/dist}"
mkdir -p "${OUTPUT_DIR}"
OUTPUT_DIR="$(cd "${OUTPUT_DIR}" && pwd)"
WORK_DIR="${WORK_DIR:-$(mktemp -d)}"
APPDIR="${WORK_DIR}/AppDir"

PYTHON_APPIMAGE_URL="https://github.com/niess/python-appimage/releases/download/python${PYTHON_VERSION}/python${PYTHON_PATCH}-${PYTHON_TAG}-${PLATFORM_TAG}_x86_64.AppImage"
URUNTIME_URL="https://github.com/VHSgunzo/uruntime/releases/download/${URUNTIME_VERSION}/uruntime-appimage-squashfs-x86_64"

download() {
    curl --fail --location --retry 3 --silent --show-error "$1" --output "$2"
}

echo "Building the AppImage in ${WORK_DIR}"
cd "${WORK_DIR}"

[ -f python.AppImage ] || download "${PYTHON_APPIMAGE_URL}" python.AppImage
[ -f uruntime ] || download "${URUNTIME_URL}" uruntime
chmod +x python.AppImage uruntime

rm -rf squashfs-root "${APPDIR}"
./python.AppImage --appimage-extract >/dev/null
mv squashfs-root "${APPDIR}"
PYTHON_HOME="${APPDIR}/opt/python${PYTHON_VERSION}"
PYTHON="${PYTHON_HOME}/bin/python${PYTHON_VERSION}"

# Resolve wheels for the oldest supported glibc, not for the build host.
"${PYTHON}" -m pip install --quiet --upgrade uv
"${PYTHON}" -m uv pip install \
    --python "${PYTHON}" \
    --python-platform "x86_64-${PLATFORM_TAG}" \
    --link-mode copy \
    --compile-bytecode \
    "${ROOT_DIR}"
"${PYTHON}" -m uv pip uninstall --python "${PYTHON}" uv pip >/dev/null 2>&1 || true

VERSION="$("${PYTHON}" -c 'import importlib.metadata as m; print(m.version("ansys-aedt-toolkits-antenna"))')"
# Fixed file name so releases/latest/download/<name> stays stable across versions.
OUTPUT="${OUTPUT_DIR}/Antenna-Toolkit-x86_64.AppImage"

# Console scripts installed by pip have an absolute shebang from the build host.
find "${PYTHON_HOME}/bin" -mindepth 1 ! -name 'python*' -delete

bash "${SCRIPT_DIR}/bundle_libs.sh" "${APPDIR}" "${PYTHON_VERSION}"
bash "${SCRIPT_DIR}/prune_appdir.sh" "${APPDIR}" "${PYTHON_VERSION}"

# Fail early if pruning removed something the toolkit imports.
QT_QPA_PLATFORM=offscreen "${PYTHON}" - <<'EOF'
import importlib

for name in (
    "ansys.aedt.toolkits.antenna.run_toolkit",
    "ansys.aedt.toolkits.antenna.backend.run_backend",
    "ansys.aedt.toolkits.antenna.ui.run_frontend",
    "ansys.aedt.core.visualization.advanced.farfield_visualization",
    "ansys.aedt.core.visualization.advanced.touchstone_parser",
    "ansys.tools.visualization_interface",
    "ansys.tools.visualization_interface.backends.pyvista",
    "pyvistaqt",
    "pyqtgraph",
    "qdarkstyle",
    "skrf",
    "matplotlib.pyplot",
    "PySide6.QtSvgWidgets",
    "PySide6.QtOpenGLWidgets",
):
    importlib.import_module(name)
print("Import check passed")
EOF

sed "s/@PYTHON_VERSION@/${PYTHON_VERSION}/g" "${SCRIPT_DIR}/AppRun" > "${APPDIR}/AppRun"
chmod +x "${APPDIR}/AppRun"

rm -f "${APPDIR}"/*.desktop "${APPDIR}"/*.png "${APPDIR}"/.DirIcon
rm -rf "${APPDIR}"/usr/share/applications "${APPDIR}"/usr/share/icons "${APPDIR}"/usr/share/metainfo
install -Dm644 "${SCRIPT_DIR}/${APP_ID}.desktop" "${APPDIR}/usr/share/applications/${APP_ID}.desktop"
cp "${SCRIPT_DIR}/${APP_ID}.desktop" "${APPDIR}/${APP_ID}.desktop"
install -Dm644 "${ROOT_DIR}/installer/assets/antenna.png" "${APPDIR}/usr/share/icons/hicolor/256x256/apps/${APP_ID}.png"
cp "${ROOT_DIR}/installer/assets/antenna.png" "${APPDIR}/${APP_ID}.png"
ln -sf "${APP_ID}.png" "${APPDIR}/.DirIcon"

# Large images must still start without FUSE, so always allow extraction.
sed -i 's|URUNTIME_EXTRACT=[0-9]|URUNTIME_EXTRACT=2|' uruntime

rm -f image.squashfs
./uruntime --appimage-mksquashfs "${APPDIR}" image.squashfs \
    -root-owned -noappend -comp zstd -Xcompression-level 19 -b 1M -quiet
cat uruntime image.squashfs > "${OUTPUT}"
chmod +x "${OUTPUT}"

echo "Created ${OUTPUT} for version ${VERSION} ($(du -h "${OUTPUT}" | cut -f1))"
