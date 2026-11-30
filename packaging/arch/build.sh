#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=$(mkdir -p "${2:-"$PWD/dist"}" && CDPATH= cd -- "${2:-"$PWD/dist"}" && pwd)
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v makepkg >/dev/null 2>&1 || { printf 'makepkg is required\n' >&2; exit 1; }
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
tar --sort=name --mtime="@${SOURCE_DATE_EPOCH:-0}" --owner=0 --group=0 --numeric-owner \
    -cJf "$work/wineoffice-root.tar.xz" -C "$stage" .
cp "$script_dir/PKGBUILD" "$work/PKGBUILD"
version=$(sed -n 's/^Wine version //p' "$script_dir/../../VERSION" | head -n 1)
[ -n "$version" ] || version=1.0
version=$(printf '%s' "$version" | tr '-' '_')
sed -i "s/^pkgver=.*/pkgver=$version/" "$work/PKGBUILD"
checksum=$(sha256sum "$work/wineoffice-root.tar.xz" | cut -d ' ' -f 1)
sed -i "s/sha256sums=('SKIP')/sha256sums=('$checksum')/" "$work/PKGBUILD"
(
    cd "$work"
    makepkg --clean --force --nodeps
)
find "$work" -maxdepth 1 -type f -name '*.pkg.tar.zst' -exec cp -t "$output_dir" -- {} +
