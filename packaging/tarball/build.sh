#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 4 ]; then
    printf 'Usage: %s BUILD_DIR [OUTPUT_DIR] [zst|xz]\n       %s --stage-root STAGE_ROOT [OUTPUT_DIR] [zst|xz]\n' "$0" "$0" >&2
    exit 2
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(dirname -- "$script_dir")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
payload=$work/payload
if [ "$1" = --stage-root ]; then
    [ "$#" -ge 2 ] || { printf 'A stage root is required after --stage-root\n' >&2; exit 2; }
    stage=$(CDPATH= cd -- "$2" && pwd)
    output_dir=${3:-"$PWD/dist"}
    format=${4:-zst}
    [ -x "$stage/opt/wineoffice/bin/wineoffice" ] || {
        printf 'Stage root does not contain opt/wineoffice/bin/wineoffice\n' >&2
        exit 1
    }
    mkdir -p "$payload"
    cp -a "$stage/." "$payload/"
else
    build_dir=$1
    output_dir=${2:-"$PWD/dist"}
    format=${3:-zst}
    "$script_dir/build-stage.sh" "$build_dir" "$payload"
fi

install -m 755 "$script_dir/tarball/install.sh" "$payload/INSTALL.sh"
install -m 755 "$script_dir/tarball/uninstall.sh" "$payload/UNINSTALL.sh"
install -m 644 "$repo_root/README.md" "$payload/README.md"
mkdir -p "$output_dir"
output_dir=$(CDPATH= cd -- "$output_dir" && pwd)
version=$(sed -n 's/^Wine version //p' "$repo_root/VERSION" | head -n 1)
[ -n "$version" ] || version=source
archive="wineoffice-$version-linux-$(uname -m)-binaries"
epoch=${SOURCE_DATE_EPOCH:-0}

case "$format" in
    zst)
        command -v zstd >/dev/null 2>&1 || { printf 'zstd is required for .tar.zst output\n' >&2; exit 1; }
        tar --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
            --zstd -cf "$output_dir/$archive.tar.zst" -C "$payload" .
        ;;
    xz)
        tar --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
            -cJf "$output_dir/$archive.tar.xz" -C "$payload" .
        ;;
    *) printf 'Unsupported archive format: %s (choose zst or xz)\n' "$format" >&2; exit 2 ;;
esac
