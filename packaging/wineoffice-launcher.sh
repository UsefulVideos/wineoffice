#!/bin/sh

set -eu

launcher=$(readlink -f -- "$0")
bindir=$(dirname -- "$launcher")
root=$(dirname -- "$bindir")

case "$(basename -- "$0")" in
    wineoffice-cfg) command=winecfg ;;
    wineoffice-boot) command=wineboot ;;
    wineoffice-server) command=wineserver ;;
    wineoffice64)
        if [ -x "$bindir/wine64" ]; then
            command=wine64
        else
            command=wine
        fi
        ;;
    *) command=wine ;;
esac

if [ ! -x "$bindir/$command" ]; then
    printf 'wineoffice: required executable not found: %s\n' "$bindir/$command" >&2
    exit 127
fi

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

exec "$bindir/$command" "$@"
