#!/bin/sh

set -eu

prefix=/opt/wineoffice
link=/usr/local/bin/wineoffice
action=${1:-install}

if [ "$#" -gt 1 ]; then
    printf 'Usage: %s [install|remove]\n' "$0" >&2
    exit 2
fi

case "$action" in
    install)
        if [ ! -x "$prefix/bin/wineoffice" ]; then
            printf 'wineoffice is not installed at %s/bin/wineoffice\n' "$prefix" >&2
            exit 1
        fi
        if [ -e "$link" ] || [ -L "$link" ]; then
            if [ -L "$link" ] && [ "$(readlink -- "$link")" = "$prefix/bin/wineoffice" ]; then
                exit 0
            fi
            printf 'Refusing to replace existing path: %s\n' "$link" >&2
            exit 1
        fi
        install -d -m 755 "$(dirname -- "$link")"
        ln -s "$prefix/bin/wineoffice" "$link"
        ;;
    remove)
        if [ -L "$link" ] && [ "$(readlink -- "$link")" = "$prefix/bin/wineoffice" ]; then
            rm -- "$link"
        elif [ -e "$link" ] || [ -L "$link" ]; then
            printf 'Refusing to remove unrelated path: %s\n' "$link" >&2
            exit 1
        fi
        ;;
    *)
        printf 'Usage: %s [install|remove]\n' "$0" >&2
        exit 2
        ;;
esac
