#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    printf 'Usage: %s STAGE_ROOT [OUTPUT_DIR]\n' "$0" >&2
    exit 2
fi

stage=$(CDPATH= cd -- "$1" && pwd)
output_dir=$(mkdir -p "${2:-"$PWD/dist"}" && CDPATH= cd -- "${2:-"$PWD/dist"}" && pwd)
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v rpmbuild >/dev/null 2>&1 || { printf 'rpmbuild is required\n' >&2; exit 1; }
[ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
    printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
mkdir -p "$work/BUILD" "$work/BUILDROOT" "$work/RPMS" "$work/SOURCES" "$work/SPECS" "$work/SRPMS"
tar --sort=name --mtime="@${SOURCE_DATE_EPOCH:-0}" --owner=0 --group=0 --numeric-owner \
    -cJf "$work/SOURCES/wineoffice-root.tar.xz" -C "$stage" .
cp "$script_dir/wineoffice.spec" "$work/SPECS/"
version=$(sed -n 's/^Wine version //p' "$script_dir/../../VERSION" | head -n 1)
[ -n "$version" ] || version=1.0
rpmbuild -bb "$work/SPECS/wineoffice.spec" --define "_topdir $work" \
    --define "wineoffice_version $version"
find "$work/RPMS" -type f -name '*.rpm' -exec cp -t "$output_dir" -- {} +
