#!/bin/sh

set -eu

if [ "$#" -ne 1 ]; then
    printf 'Usage: %s INSTALL_PREFIX\n' "$0" >&2
    exit 2
fi

prefix=$1
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
bindir=$prefix/bin

if [ ! -x "$bindir/wine" ]; then
    printf 'Wine executable not found in %s; install Wine into this prefix first.\n' "$bindir" >&2
    exit 1
fi
if [ ! -x "$bindir/wineserver" ]; then
    printf 'Wine server executable not found in %s; install Wine into this prefix first.\n' "$bindir" >&2
    exit 1
fi

for program in winecfg.exe wineboot.exe; do
    found=
    for candidate in \
        "$prefix"/lib/wine/*-windows/"$program" \
        "$prefix"/lib64/wine/*-windows/"$program"; do
        if [ -f "$candidate" ]; then
            found=$candidate
            break
        fi
    done
    if [ -z "$found" ]; then
        printf 'Wine Windows executable not found under %s/lib/wine or %s/lib64/wine: %s\n' \
            "$prefix" "$prefix" "$program" >&2
        exit 1
    fi
done

install -d "$bindir"
install -m 755 "$script_dir/wineoffice-launcher.sh" "$bindir/wineoffice"
for alias in wineoffice64 wineoffice-cfg wineoffice-boot wineoffice-server; do
    ln -sfn wineoffice "$bindir/$alias"
done
install -m 755 "$script_dir/wineoffice-prefix" "$bindir/wineoffice-prefix"
install -m 755 "$script_dir/office/wineoffice-office" "$bindir/wineoffice-office"
