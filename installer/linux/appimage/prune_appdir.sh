#!/usr/bin/env bash
# Remove files from the AppDir that the Antenna Toolkit never loads.
#
# pyaedt[all] and pyside6 pull in notebook, GIS, HDF5 and PDF stacks plus
# every Qt add-on module. The toolkit only uses Qt Widgets/Gui/Core/Svg/OpenGL,
# pyvista/VTK, matplotlib, scikit-rf and the pyaedt far-field and Touchstone
# helpers, so the rest is dropped. smoke_test.sh and the import check in
# build_appimage.sh guard against removing something that is still needed.
#
# Usage: prune_appdir.sh <AppDir> <python-version>
set -euo pipefail

APPDIR="$1"
PYTHON_VERSION="$2"
SP="${APPDIR}/opt/python${PYTHON_VERSION}/lib/python${PYTHON_VERSION}/site-packages"
PYSIDE="${SP}/PySide6"
QT="${PYSIDE}/Qt"

before="$(du -sm "${APPDIR}" | cut -f1)"

# Remove every file listed in the RECORD of the given distributions, plus the
# bytecode that uv compiled after installing them (not listed in RECORD).
remove_dist() {
    local dist record
    for dist in "$@"; do
        for record in "${SP}/${dist}"-[0-9]*.dist-info/RECORD; do
            [ -f "${record}" ] || continue
            (
                cd "${SP}"
                files="$(cut -d, -f1 "${record}")"
                printf '%s\n' "${files}" | xargs -r -d '\n' rm -f --
                printf '%s\n' "${files}" | sed -n 's|^\(.*/\)\?\([^/]*\)\.py$|\1__pycache__/\2.*.pyc|p' \
                    | while read -r pattern; do rm -f -- ${pattern}; done
            )
            rm -rf "$(dirname "${record}")"
        done
    done
}

# Notebook, kernel and debugger stack (only used by pyaedt in Jupyter).
remove_dist jupyterlab jupyterlab_server jupyter_server jupyter_server_terminals jupyter_server_proxy \
    jupyter_lsp jupyter_builder notebook_shim nbconvert nbclient terminado jupyterlab_widgets \
    widgetsnbextension jupyterlab_pygments anywidget ipywidgets ipykernel debugpy jedi parso babel
# GIS stack (pyaedt OpenStreetMap import).
remove_dist osmnx geopandas pyogrio pyproj shapely
# HDF5 and PDF report stacks.
remove_dist tables blosc2 pdf_oxide
# trame stays: ansys-tools-visualization-interface calls find_spec("trame.app"),
# which raises ModuleNotFoundError instead of returning None when trame is missing.

# Qt add-on modules (WebEngine, 3D, Multimedia...) are not used. Remove only the
# files that pyside6_essentials does not also own, such as PySide6/__init__.py.
for record in "${SP}"/pyside6_addons-[0-9]*.dist-info/RECORD; do
    [ -f "${record}" ] || continue
    (cd "${SP}" && cut -d, -f1 "${record}" | grep -vxF -f <(cut -d, -f1 pyside6_essentials-[0-9]*.dist-info/RECORD) \
        | grep -v '\.dist-info/' | xargs -r -d '\n' rm -f --)
    rm -rf "$(dirname "${record}")"
done
rm -rf "${QT}/translations" "${QT}/qml" "${QT}/metatypes" "${QT}/libexec" "${QT}/resources"
rm -rf "${PYSIDE}"/{include,typesystems,glue,scripts,doc,QtAsyncio}
rm -f "${PYSIDE}"/{assistant,balsam,balsamui,designer,linguist,lrelease,lupdate,qmlformat,qmllint,qmlls,qsb,svgtoqml}
rm -f "${PYSIDE}"/Qt{Designer,Help,Qml,Quick,QuickControls2,QuickTest,QuickWidgets,Sql,UiTools,Test,DBus,Concurrent,ExampleIcons}.*
rm -f "${QT}"/lib/libQt6{Designer,DesignerComponents,Help,Qml,QmlModels,QmlMeta,QmlWorkerScript,QmlCompiler,Quick,QuickControls2,QuickControls2Impl,QuickDialogs2,QuickDialogs2QuickImpl,QuickDialogs2Utils,QuickLayouts,QuickParticles,QuickShapes,QuickTemplates2,QuickTest,QuickWidgets,QuickEffects,QuickTimeline,QuickVectorImage,LanguageServer,ShaderTools,Sql,UiTools,Test,Concurrent,LabsAnimation,LabsFolderListModel,LabsPlatform,LabsQmlModels,LabsSettings,LabsSharedImage,LabsSynchronizer,LabsWavefrontMesh}*.so*
rm -f "${QT}"/lib/libQt6QuickControls2*.so* "${QT}"/lib/libQt6Labs*.so* "${QT}"/lib/libQt6Qml*.so*
rm -rf "${QT}"/plugins/{qmltooling,qmllint,qmlls,sqldrivers,designer,assetimporters,sceneparsers,renderers,renderplugins,geometryloaders,multimedia,position,sensors,texttospeech,webview,canbus,generic}

# Test suites, type stubs and C headers.
find "${SP}" -depth -type d -name tests -prune -exec rm -rf {} +
find "${SP}" -type d -name "include" -path "*/numpy/_core/*" -prune -exec rm -rf {} +
find "${SP}" -name "*.pyi" -delete

# Leftover empty directories would import as namespace packages and fool
# optional-dependency checks such as importlib.util.find_spec("trame.app").
find "${SP}" -depth -type d -empty -delete

# Debug symbols only.
find "${SP}" "${APPDIR}/usr/lib" -type f \( -name "*.so" -o -name "*.so.*" \) -print0 \
    | xargs -0 -r -P "$(nproc)" -n 16 strip --strip-debug 2>/dev/null || true

after="$(du -sm "${APPDIR}" | cut -f1)"
echo "Pruned AppDir from ${before} MB to ${after} MB"
