#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=$(mkdir -p "${2:-"$PWD/dist"}" && CDPATH= cd -- "${2:-"$PWD/dist"}" && pwd)
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v flatpak-builder >/dev/null 2>&1 || { printf 'flatpak-builder is required\n' >&2; exit 1; }
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
cp "$script_dir/org.wineoffice.WineOffice.yml" "$work/manifest.yml"
cp -a "$stage/opt/wineoffice" "$work/wineoffice"
flatpak-builder --user --install-deps-from=flathub --force-clean \
    --repo="$work/repo" "$work/build" "$work/manifest.yml"
flatpak build-bundle "$work/repo" "$output_dir/wineoffice.flatpak" \
    org.wineoffice.WineOffice stable
