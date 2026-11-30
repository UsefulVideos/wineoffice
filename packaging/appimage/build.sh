#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=${2:-"$PWD/dist"}
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
appimage_tool=${APPIMAGETOOL:-appimagetool}
command -v "$appimage_tool" >/dev/null 2>&1 || {
    printf 'appimagetool is required (or set APPIMAGETOOL)\n' >&2
    exit 1
}
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
appdir=$work/WineOffice.AppDir
mkdir -p "$appdir/opt"
cp -a "$stage/opt/wineoffice" "$appdir/opt/"
install -m 755 "$script_dir/AppRun" "$appdir/AppRun"
install -m 644 "$script_dir/wineoffice.desktop" "$appdir/wineoffice.desktop"
install -m 644 "$script_dir/wineoffice.svg" "$appdir/wineoffice.svg"
install -d "$output_dir"
version=$(sed -n 's/^Wine version //p' "$script_dir/../../VERSION" | head -n 1)
[ -n "$version" ] || version=source
ARCH=${ARCH:-$(uname -m)}
export ARCH
"$appimage_tool" "$appdir" "$output_dir/WineOffice-$version-$ARCH.AppImage"
