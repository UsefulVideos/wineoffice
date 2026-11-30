#!/bin/sh

set -eu

target_prefix=/opt/wineoffice
link=/usr/local/bin/wineoffice

if [ "$(id -u)" -ne 0 ]; then
    printf 'Run this uninstaller as root (for example: sudo ./uninstall.sh).\n' >&2
    exit 1
fi
if [ ! -f "$target_prefix/.wineoffice-install" ]; then
    printf 'Refusing to remove %s: installation marker not found.\n' "$target_prefix" >&2
    exit 1
fi
printf 'Remove %s? This does not remove user prefixes under ~/.wineoffice. [y/N] ' "$target_prefix" >&2
read answer
case "$answer" in y|Y|yes|YES) ;; *) printf 'Cancelled.\n'; exit 0 ;; esac

if [ -L "$link" ] && [ "$(readlink -- "$link")" = "$target_prefix/bin/wineoffice" ]; then
    rm -- "$link"
fi
rm -rf -- "$target_prefix"
printf 'Removed %s\n' "$target_prefix"
