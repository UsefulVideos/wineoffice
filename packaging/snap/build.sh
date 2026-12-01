#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=$(mkdir -p "${2:-"$PWD/dist"}" && CDPATH= cd -- "${2:-"$PWD/dist"}" && pwd)
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v snapcraft >/dev/null 2>&1 || { printf 'snapcraft is required\n' >&2; exit 1; }
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
cp "$script_dir/snapcraft.yaml" "$work/snapcraft.yaml"
cp -a "$stage/opt/wineoffice" "$work/wineoffice"
version=$(sed -n 's/^Wine version //p' "$script_dir/../../VERSION" | head -n 1)
[ -n "$version" ] || version=1.0
sed -i "s/^version: '1.0'$/version: '$version'/" "$work/snapcraft.yaml"
(
    cd "$work"
    snapcraft pack --destructive-mode --output "$work"
)
snap_package=$(find "$work" -maxdepth 1 -type f -name '*.snap' -print -quit)
[ -n "$snap_package" ] || { printf 'Snapcraft did not create a snap package\n' >&2; exit 1; }
cp "$snap_package" "$output_dir/"
