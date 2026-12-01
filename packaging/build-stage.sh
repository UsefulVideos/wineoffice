#!/bin/sh

set -eu

if [ "$#" -ne 2 ]; then
    printf 'Usage: %s OUT_OF_TREE_BUILD_DIR EMPTY_STAGE_ROOT\n' "$0" >&2
    exit 2
fi

build_dir=$(CDPATH= cd -- "$1" && pwd)
stage=$2
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ ! -f "$build_dir/Makefile" ]; then
    printf 'No configured build Makefile in %s\n' "$build_dir" >&2
    exit 1
fi
if ! grep -Eq '^prefix[[:space:]]*=[[:space:]]*/opt/wineoffice[[:space:]]*$' "$build_dir/Makefile"; then
    printf 'Build must be configured with --prefix=/opt/wineoffice\n' >&2
    exit 1
fi
mkdir -p "$stage"
if [ -n "$(find "$stage" -mindepth 1 -print -quit)" ]; then
    printf 'Stage root must be empty: %s\n' "$stage" >&2
    exit 1
fi

wine64_dir=$(sed -n 's/^wine64dir = //p' "$build_dir/Makefile")
if [ -n "$wine64_dir" ]; then
    wine64_build_dir=$build_dir/$wine64_dir
    if [ ! -f "$wine64_build_dir/Makefile" ]; then
        printf 'Configured 64-bit build directory not found: %s\n' "$wine64_build_dir" >&2
        exit 1
    fi
    wine64_build_dir=$(CDPATH= cd -- "$wine64_build_dir" && pwd)
    if ! grep -Eq '^prefix[[:space:]]*=[[:space:]]*/opt/wineoffice[[:space:]]*$' \
        "$wine64_build_dir/Makefile"; then
        printf '64-bit build must be configured with --prefix=/opt/wineoffice\n' >&2
        exit 1
    fi
    make -C "$wine64_build_dir" install DESTDIR="$stage"
    if [ ! -x "$stage/opt/wineoffice/bin/wine" ]; then
        printf '64-bit Wine executable was not installed into %s\n' "$stage/opt/wineoffice/bin" >&2
        exit 1
    fi
    install -m 755 "$stage/opt/wineoffice/bin/wine" "$stage/opt/wineoffice/bin/wine64"
fi

make -C "$build_dir" install DESTDIR="$stage"

validate_schannel_module()
{
    arch=$1
    module=$stage/opt/wineoffice/lib/wine/$arch-unix/secur32.so
    if [ ! -f "$module" ]; then
        printf 'Missing %s Schannel Unix module: %s\n' "$arch" "$module" >&2
        exit 1
    fi
    if ! nm -D "$module" 2>/dev/null | grep -Fq '__wine_unix_call_funcs' ||
       ! strings "$module" | grep -Fq 'libgnutls.so.30'; then
        printf '%s Schannel Unix module lacks GnuTLS support; install the matching GnuTLS development files and rebuild.\n' \
            "$arch" >&2
        exit 1
    fi
}

validate_schannel_module i386
validate_schannel_module x86_64

validate_wayland_driver()
{
    arch=$1
    build_tree=$2

    if ! grep -q '^DISABLED_SUBDIRS[[:space:]]*=' "$build_tree/Makefile"; then
        printf 'Cannot determine whether the %s Wayland driver is enabled from %s\n' \
            "$arch" "$build_tree/Makefile" >&2
        exit 1
    fi
    disabled_subdirs=$(sed -n 's/^DISABLED_SUBDIRS[[:space:]]*=[[:space:]]*//p' "$build_tree/Makefile")
    case " $disabled_subdirs " in
        *" dlls/winewayland.drv "*) return ;;
    esac

    if [ ! -f "$build_tree/dlls/winewayland.drv/Makefile" ]; then
        printf '%s Wayland driver is enabled but its build Makefile is missing.\n' "$arch" >&2
        exit 1
    fi

    for module in \
        "$stage/opt/wineoffice/lib/wine/$arch-windows/winewayland.drv" \
        "$stage/opt/wineoffice/lib/wine/$arch-unix/winewayland.so"; do
        if [ ! -f "$module" ]; then
            printf '%s Wayland driver is enabled but not installed: %s\n' "$arch" "$module" >&2
            exit 1
        fi
    done
}

if [ -n "$wine64_dir" ]; then
    validate_wayland_driver x86_64 "$wine64_build_dir"
fi
validate_wayland_driver i386 "$build_dir"

"$script_dir/install-launchers.sh" "$stage/opt/wineoffice"
