#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
home=${HOME:?HOME must be set}
build_root=$home/wineoffice-build
build64=$build_root/build64
jobs=${WINEOFFICE_JOBS:-$(nproc)}

fail()
{
    printf 'wineoffice fast build: %s\n' "$*" >&2
    exit 1
}

case "$jobs" in
    ''|*[!0-9]*) fail "WINEOFFICE_JOBS must be a positive integer" ;;
esac
[ "$jobs" -gt 0 ] || fail "WINEOFFICE_JOBS must be a positive integer"
[ ! -L "$build_root" ] || fail "$build_root must not be a symlink"
mkdir -p "$build64"
build_root=$(CDPATH= cd -- "$build_root" && pwd -P)
case "$build_root/" in
    "$repo_root/"*) fail "build directory must stay outside the source tree" ;;
esac
[ ! -L "$build64" ] || fail "refusing to build through symlink: $build64"

if [ ! -f "$build64/Makefile" ]; then
    if [ -n "$(find "$build64" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
        fail "refusing to configure non-empty build directory without a Makefile"
    fi
    (
        cd "$build64"
        "$repo_root/configure" --prefix=/opt/wineoffice --libdir=/opt/wineoffice/lib \
            --enable-win64 --with-mingw
    )
fi

make -C "$build64" -j"$jobs" \
    include/wtypes.h include/objsafe.h include/docobj.h include/dispex.h include/msxml6.h \
    dlls/msxml3/x86_64-windows/domdoc.o \
    dlls/msxml6/tests/x86_64-windows/domdoc.o
