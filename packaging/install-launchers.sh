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

install -d "$bindir"
install -m 755 "$script_dir/wineoffice-launcher.sh" "$bindir/wineoffice"
for alias in wineoffice64 wineoffice-cfg wineoffice-boot wineoffice-server; do
    ln -sfn wineoffice "$bindir/$alias"
done
install -m 755 "$script_dir/wineoffice-prefix" "$bindir/wineoffice-prefix"
install -m 755 "$script_dir/office/wineoffice-office" "$bindir/wineoffice-office"
