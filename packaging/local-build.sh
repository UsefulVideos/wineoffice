#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
home=${HOME:?HOME must be set}
build_root=$home/wineoffice-build
build64=$build_root/build64
build32=$build_root/build32
stage=$build_root/stage
dist=$build_root/dist
clean_build=${WINEOFFICE_CLEAN_BUILD:-0}
jobs=${WINEOFFICE_JOBS:-$(nproc)}

fail()
{
    printf 'wineoffice local build: %s\n' "$*" >&2
    exit 1
}

report_repository_state()
{
    result=$?
    trap - EXIT
    printf '\nRepository state (no files are staged or committed by this task):\n'
    git -C "$repo_root" status --short --branch
    git -C "$repo_root" branch -vv
    git -C "$repo_root" remote -v
    if upstream=$(git -C "$repo_root" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null); then
        printf 'Tracking branch: %s\n' "$upstream"
    else
        printf 'Warning: current branch has no configured upstream.\n' >&2
    fi
    exit "$result"
}
trap report_repository_state EXIT

case "$clean_build" in
    0|1) ;;
    *) fail "WINEOFFICE_CLEAN_BUILD must be 0 or 1" ;;
esac
case "$jobs" in
    ''|*[!0-9]*) fail "WINEOFFICE_JOBS must be a positive integer" ;;
esac
[ "$jobs" -gt 0 ] || fail "WINEOFFICE_JOBS must be a positive integer"

if [ -L "$build_root" ]; then
    fail "$build_root must not be a symlink"
fi
mkdir -p "$build_root"
build_root=$(CDPATH= cd -- "$build_root" && pwd -P)
case "$build_root/" in
    "$repo_root/"*) fail "build directory must stay outside the source tree" ;;
esac

prepare_build_tree()
{
    dir=$1
    shift
    if [ -L "$dir" ]; then
        fail "refusing to build through symlink: $dir"
    fi
    mkdir -p "$dir"
    if [ -f "$dir/Makefile" ]; then
        if [ "$clean_build" -eq 1 ]; then
            make -C "$dir" distclean
        else
            return 0
        fi
    elif [ -n "$(find "$dir" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
        fail "refusing to remove unrecognized files in $dir"
    fi
    (
        cd "$dir"
        "$repo_root/configure" --prefix=/opt/wineoffice --libdir=/opt/wineoffice/lib "$@"
    )
}

reset_managed_output()
{
    dir=$1
    marker=$2
    if [ -e "$dir" ] || [ -L "$dir" ]; then
        [ ! -L "$dir" ] || fail "refusing to replace symlink: $dir"
        [ -f "$build_root/$marker" ] || fail "refusing to clean unmarked output: $dir"
        rm -rf -- "$dir"
    fi
    mkdir "$dir"
    : >"$build_root/$marker"
}

prepare_build_tree "$build64" --enable-win64 --with-mingw
prepare_build_tree "$build32" --with-wine64=../build64 --with-mingw
reset_managed_output "$stage" .wineoffice-stage-output
reset_managed_output "$dist" .wineoffice-dist-output

make -C "$build64" -j"$jobs"
make -C "$build32" -j"$jobs"
make -C "$build32" dlls/msxml6/tests/i386-windows/domdoc.ok

"$script_dir/build-stage.sh" "$build32" "$stage"

if command -v zstd >/dev/null 2>&1; then
    "$script_dir/tarball/build.sh" --stage-root "$stage" "$dist" zst
else
    printf 'Skipping .tar.zst: zstd is not installed.\n' >&2
fi
if command -v xz >/dev/null 2>&1; then
    "$script_dir/tarball/build.sh" --stage-root "$stage" "$dist" xz
else
    printf 'Skipping .tar.xz: xz is not installed.\n' >&2
fi

appimage_tool=${APPIMAGETOOL:-appimagetool}
if command -v "$appimage_tool" >/dev/null 2>&1; then
    APPIMAGETOOL=$appimage_tool "$script_dir/appimage/build.sh" "$stage" "$dist"
else
    printf 'Skipping AppImage: appimagetool is not installed or executable.\n' >&2
fi
if command -v snapcraft >/dev/null 2>&1; then
    "$script_dir/snap/build.sh" "$stage" "$dist"
else
    printf 'Skipping Snap: snapcraft is not installed.\n' >&2
fi
if command -v flatpak-builder >/dev/null 2>&1 && command -v flatpak >/dev/null 2>&1; then
    "$script_dir/flatpak/build.sh" "$stage" "$dist"
else
    printf 'Skipping Flatpak: flatpak-builder and flatpak are both required.\n' >&2
fi
if command -v rpmbuild >/dev/null 2>&1; then
    "$script_dir/rpm/build.sh" "$stage" "$dist"
else
    printf 'Skipping RPM: rpmbuild is not installed.\n' >&2
fi
if command -v dpkg-deb >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
    "$script_dir/debian/build.sh" "$stage" "$dist"
else
    printf 'Skipping DEB: both dpkg-deb and dpkg are required.\n' >&2
fi
if command -v makepkg >/dev/null 2>&1; then
    "$script_dir/arch/build.sh" "$stage" "$dist"
else
    printf 'Skipping Arch package: makepkg is not installed.\n' >&2
fi

printf '\nPackage outputs: %s\n' "$dist"
find "$dist" -maxdepth 1 -type f -printf '  %f\n' | sort
