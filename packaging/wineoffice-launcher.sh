#!/bin/sh

set -eu

launcher=$(readlink -f -- "$0")
bindir=$(dirname -- "$launcher")
root=$(dirname -- "$bindir")
invoked_as=$(basename -- "$0")

command=wine
windows_program=

case "$invoked_as" in
    wineoffice-cfg) windows_program=winecfg.exe ;;
    wineoffice-boot) windows_program=wineboot.exe ;;
    wineoffice-server) command=wineserver ;;
    wineoffice64)
        if [ -x "$bindir/wine64" ]; then
            command=wine64
        fi
        ;;
    wineoffice) ;;
    wineoffice-*)
        printf 'wineoffice: unknown helper command: %s\n' "$invoked_as" >&2
        exit 2
        ;;
    *) ;;
esac

PATH="$bindir${PATH:+:$PATH}"
export PATH

library_path=
for directory in "$root/lib" "$root/lib64" "$root/lib/wine"; do
    if [ -d "$directory" ]; then
        library_path="${library_path:+$library_path:}$directory"
    fi
done
if [ -n "${LD_LIBRARY_PATH:-}" ]; then
    library_path="${library_path:+$library_path:}$LD_LIBRARY_PATH"
fi
if [ -n "$library_path" ]; then
    LD_LIBRARY_PATH=$library_path
    export LD_LIBRARY_PATH
fi

dll_path=
for directory in "$root/lib/wine" "$root/lib64/wine"; do
    if [ -d "$directory" ]; then
        dll_path="${dll_path:+$dll_path:}$directory"
    fi
done
if [ -n "${WINEDLLPATH:-}" ]; then
    dll_path="${dll_path:+$dll_path:}$WINEDLLPATH"
fi
if [ -n "$dll_path" ]; then
    WINEDLLPATH=$dll_path
    export WINEDLLPATH
fi

WINEPREFIX=${WINEPREFIX:-"${HOME:?HOME must be set}/.wineoffice"}
export WINEPREFIX

if ! mkdir -p -- "$WINEPREFIX"; then
    printf 'wineoffice: unable to create WINEPREFIX directory: %s\n' "$WINEPREFIX" >&2
    exit 1
fi

if [ "$command" = wine ] && [ -x "$bindir/wine64" ]; then
    if [ -f "$WINEPREFIX/system.reg" ]; then
        if grep -q '^#arch=win64$' "$WINEPREFIX/system.reg"; then
            command=wine64
        fi
    elif [ "${WINEARCH:-}" = win64 ]; then
        command=wine64
    fi
fi

if [ ! -x "$bindir/$command" ]; then
    printf 'wineoffice: required executable not found: %s\n' "$bindir/$command" >&2
    exit 127
fi

windows_executable=
if [ -n "$windows_program" ]; then
    architectures='i386 x86_64'
    if [ "$command" = wine64 ]; then
        architectures='x86_64 i386'
    fi
    for architecture in $architectures; do
        for library in lib lib64; do
            candidate=$root/$library/wine/$architecture-windows/$windows_program
            if [ -f "$candidate" ]; then
                windows_executable=$candidate
                break
            fi
        done
        [ -z "$windows_executable" ] || break
    done
    if [ -z "$windows_executable" ]; then
        for candidate in \
            "$root"/lib/wine/*-windows/"$windows_program" \
            "$root"/lib64/wine/*-windows/"$windows_program"; do
            if [ -f "$candidate" ]; then
                windows_executable=$candidate
                break
            fi
        done
    fi
    if [ -z "$windows_executable" ]; then
        printf 'wineoffice: required Windows executable not found under %s/lib/wine or %s/lib64/wine: %s\n' \
            "$root" "$root" "$windows_program" >&2
        exit 127
    fi
fi

if [ -n "$windows_executable" ]; then
    exec "$bindir/$command" "$windows_executable" "$@"
fi

exec "$bindir/$command" "$@"
