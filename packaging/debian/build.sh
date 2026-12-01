#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=$(mkdir -p "${2:-"$PWD/dist"}" && CDPATH= cd -- "${2:-"$PWD/dist"}" && pwd)
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v dpkg-deb >/dev/null 2>&1 || { printf 'dpkg-deb is required\n' >&2; exit 1; }
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
root=$work/root
mkdir -p "$root/DEBIAN" "$root/usr/bin"
cp -a "$stage/opt" "$root/"
ln -s /opt/wineoffice/bin/wineoffice "$root/usr/bin/wineoffice"
architecture=${DEB_HOST_ARCH:-$(dpkg --print-architecture)}
version=$(sed -n 's/^Wine version //p' "$script_dir/../../VERSION" | head -n 1)
[ -n "$version" ] || version=1.0
sed -e "s/@ARCH@/$architecture/" -e "s/@VERSION@/$version/" \
    "$script_dir/control.in" >"$root/DEBIAN/control"
install -m 644 "$script_dir/copyright" "$root/DEBIAN/copyright"
dpkg-deb --root-owner-group --build "$root" "$output_dir/wineoffice_${version}_${architecture}.deb"
