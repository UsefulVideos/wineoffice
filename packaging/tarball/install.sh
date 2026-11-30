#!/bin/sh

set -eu

source_root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
source_prefix=$source_root/opt/wineoffice
target_prefix=/opt/wineoffice
target_parent=$(dirname -- "$target_prefix")

if [ "$(id -u)" -ne 0 ]; then
    printf 'Run this installer as root (for example: sudo ./install.sh).\n' >&2
    exit 1
fi
if [ ! -x "$source_prefix/bin/wineoffice" ]; then
    printf 'Archive does not contain %s/bin/wineoffice\n' "$source_prefix" >&2
    exit 1
fi

install -d "$target_parent"
cp -a "$source_prefix" "$target_parent/"
touch "$target_prefix/.wineoffice-install"

link=/usr/local/bin/wineoffice
if [ ! -e "$link" ] && [ ! -L "$link" ]; then
    install -d -m 755 /usr/local/bin
    ln -s "$target_prefix/bin/wineoffice" "$link"
elif [ -L "$link" ] && [ "$(readlink -- "$link")" = "$target_prefix/bin/wineoffice" ]; then
    :
else
    printf 'Not changing existing path %s; create the launcher link manually if desired.\n' "$link" >&2
fi

printf 'Installed WineOffice under %s\n' "$target_prefix"
