#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM

bindir=$work/install/bin
prefix=$work/prefixes/office2007
mkdir -p "$bindir" "$prefix/drive_c/Program Files/Office" "$work/prefixes/office2010/drive_c/Office"
mkdir -p "$work/incomplete/bin"
touch "$work/incomplete/bin/wine" "$work/incomplete/bin/wineserver"
chmod 755 "$work/incomplete/bin/wine" "$work/incomplete/bin/wineserver"
if "$script_dir/install-launchers.sh" "$work/incomplete" 2>/dev/null; then
    printf 'Expected launcher installation without Windows helper executables to fail.\n' >&2
    exit 1
fi
mkdir -p "$work/staged/bin" "$work/staged/lib/wine/i386-windows"
touch "$work/staged/bin/wine" "$work/staged/bin/wineserver" \
    "$work/staged/lib/wine/i386-windows/winecfg.exe" \
    "$work/staged/lib/wine/i386-windows/wineboot.exe"
chmod 755 "$work/staged/bin/wine" "$work/staged/bin/wineserver"
"$script_dir/install-launchers.sh" "$work/staged"
[ -x "$work/staged/bin/wineoffice-office" ]
cmp "$script_dir/office/wineoffice-office" "$work/staged/bin/wineoffice-office"
for alias in wineoffice64 wineoffice-cfg wineoffice-boot wineoffice-server; do
    [ -L "$work/staged/bin/$alias" ]
done

cp "$script_dir/wineoffice-prefix" "$bindir/wineoffice-prefix"
cp "$script_dir/office/wineoffice-office" "$bindir/wineoffice-office"
chmod 755 "$bindir/wineoffice-prefix" "$bindir/wineoffice-office"
touch "$prefix/system.reg"
touch "$prefix/drive_c/Program Files/Office/riched20.dll"
touch "$prefix/drive_c/Program Files/Office/usp10.dll"
touch "$work/prefixes/office2010/system.reg"
touch "$work/prefixes/office2010/drive_c/Office/riched20.dll"
cat >"$bindir/wineoffice" <<'EOF'
#!/bin/sh
printf '%s|%s\n' "${WINEPREFIX:-}" "$*" >>"$WINEOFFICE_TEST_LOG"
printf 'WINEDEBUG=%s\n' "${WINEDEBUG:-unset}"
EOF
chmod 755 "$bindir/wineoffice"

export HOME=$work/home
export WINEOFFICE_PREFIX_ROOT=$work/prefixes
export WINEOFFICE_TEST_LOG=$work/registry-calls
mkdir -p "$HOME"

export WINEOFFICE_LAUNCH_LOG=$work/launcher-calls
cat >"$work/staged/bin/wine" <<'EOF'
#!/bin/sh
printf 'wine|%s|%s|%s\n' "${WINEPREFIX:-}" "${1:-}" "${2:-}" >>"$WINEOFFICE_LAUNCH_LOG"
EOF
cat >"$work/staged/bin/wineserver" <<'EOF'
#!/bin/sh
printf 'server|%s|%s\n' "${WINEPREFIX:-}" "$*" >>"$WINEOFFICE_LAUNCH_LOG"
EOF
chmod 755 "$work/staged/bin/wine" "$work/staged/bin/wineserver"

"$work/staged/bin/wineoffice-cfg" --default-prefix
[ -d "$HOME/.wineoffice" ]
grep -Fq "wine|$HOME/.wineoffice|$work/staged/lib/wine/i386-windows/winecfg.exe|--default-prefix" \
    "$WINEOFFICE_LAUNCH_LOG"
WINEPREFIX=$work/custom-prefix PATH="$work/staged/bin:$PATH" wineoffice-cfg --override-prefix
[ -d "$work/custom-prefix" ]
grep -Fq "wine|$work/custom-prefix|$work/staged/lib/wine/i386-windows/winecfg.exe|--override-prefix" \
    "$WINEOFFICE_LAUNCH_LOG"

mkdir -p "$work/staged/lib/wine/x86_64-windows"
mv "$work/staged/lib/wine/i386-windows/winecfg.exe" "$work/winecfg-i386.exe"
touch "$work/staged/lib/wine/x86_64-windows/winecfg.exe"
"$work/staged/bin/wineoffice-cfg" --architecture-fallback
grep -Fq "wine|$HOME/.wineoffice|$work/staged/lib/wine/x86_64-windows/winecfg.exe|--architecture-fallback" \
    "$WINEOFFICE_LAUNCH_LOG"

"$work/staged/bin/wineoffice-boot" --init
grep -Fq "wine|$HOME/.wineoffice|$work/staged/lib/wine/i386-windows/wineboot.exe|--init" \
    "$WINEOFFICE_LAUNCH_LOG"
"$work/staged/bin/wineoffice-server" --wait
grep -Fq "server|$HOME/.wineoffice|--wait" "$WINEOFFICE_LAUNCH_LOG"
"$work/staged/bin/wineoffice64" --fallback
grep -Fq "wine|$HOME/.wineoffice|--fallback|" "$WINEOFFICE_LAUNCH_LOG"
cat >"$work/staged/bin/wine64" <<'EOF'
#!/bin/sh
printf 'wine64|%s|%s\n' "${WINEPREFIX:-}" "$*" >>"$WINEOFFICE_LAUNCH_LOG"
EOF
chmod 755 "$work/staged/bin/wine64"
"$work/staged/bin/wineoffice64" --native-64
grep -Fq "wine64|$HOME/.wineoffice|--native-64" "$WINEOFFICE_LAUNCH_LOG"
mkdir -p "$work/prefixes/office64"
printf '#arch=win64\n' >"$work/prefixes/office64/system.reg"
WINEPREFIX=$work/prefixes/office64 "$work/staged/bin/wineoffice" --win64-prefix
grep -Fq "wine64|$work/prefixes/office64|--win64-prefix" "$WINEOFFICE_LAUNCH_LOG"
WINEPREFIX=$work/prefixes/office64 "$work/staged/bin/wineoffice-cfg" --win64-config
grep -Fq "wine64|$work/prefixes/office64|$work/staged/lib/wine/x86_64-windows/winecfg.exe --win64-config" \
    "$WINEOFFICE_LAUNCH_LOG"
touch "$work/staged/lib/wine/x86_64-windows/wineboot.exe"
WINEARCH=win64 WINEPREFIX=$work/prefixes/new64 "$work/staged/bin/wineoffice-boot" --init
grep -Fq "wine64|$work/prefixes/new64|$work/staged/lib/wine/x86_64-windows/wineboot.exe --init" \
    "$WINEOFFICE_LAUNCH_LOG"
WINEARCH=win64 WINEPREFIX=$work/new-boot-prefix "$work/staged/bin/wineoffice-boot" --init
[ -d "$work/new-boot-prefix" ]
grep -Fq "wine64|$work/new-boot-prefix|$work/staged/lib/wine/x86_64-windows/wineboot.exe --init" \
    "$WINEOFFICE_LAUNCH_LOG"

mkdir -p "$work/fake-bin" "$work/builds/build32" "$work/builds/build64"
mkdir -p "$work/builds/build32/dlls/winewayland.drv" \
    "$work/builds/build64/dlls/winewayland.drv"
touch "$work/builds/build32/dlls/winewayland.drv/Makefile" \
    "$work/builds/build64/dlls/winewayland.drv/Makefile"
cat >"$work/builds/build32/Makefile" <<'EOF'
prefix = /opt/wineoffice
wine64dir = ../build64
DISABLED_SUBDIRS =
EOF
cat >"$work/builds/build64/Makefile" <<'EOF'
prefix = /opt/wineoffice
DISABLED_SUBDIRS =
EOF
cat >"$work/fake-bin/make" <<'EOF'
#!/bin/sh
set -eu
build_dir=$2
for argument in "$@"; do
    case "$argument" in
        DESTDIR=*) destdir=${argument#DESTDIR=} ;;
    esac
done
prefix=$destdir/opt/wineoffice
mkdir -p "$prefix/bin"
case "$build_dir" in
    */build64)
        printf 'wine64-loader\n' >"$prefix/bin/wine"
        printf 'wineserver\n' >"$prefix/bin/wineserver"
        chmod 755 "$prefix/bin/wine" "$prefix/bin/wineserver"
        mkdir -p "$prefix/lib/wine/x86_64-windows" "$prefix/lib/wine/x86_64-unix"
        touch "$prefix/lib/wine/x86_64-windows/winecfg.exe" \
            "$prefix/lib/wine/x86_64-windows/wineboot.exe" \
            "$prefix/lib/wine/x86_64-unix/secur32.so"
        if [ "${WINEOFFICE_TEST_MISSING_WAYLAND:-}" != x86_64 ]; then
            touch "$prefix/lib/wine/x86_64-windows/winewayland.drv" \
                "$prefix/lib/wine/x86_64-unix/winewayland.so"
        fi
        ;;
    */build32)
        printf 'wine32-loader\n' >"$prefix/bin/wine"
        chmod 755 "$prefix/bin/wine"
        mkdir -p "$prefix/lib/wine/i386-windows" "$prefix/lib/wine/i386-unix"
        touch "$prefix/lib/wine/i386-windows/winecfg.exe" \
            "$prefix/lib/wine/i386-windows/wineboot.exe" \
            "$prefix/lib/wine/i386-unix/secur32.so"
        if [ "${WINEOFFICE_TEST_MISSING_WAYLAND:-}" != i386 ]; then
            touch "$prefix/lib/wine/i386-windows/winewayland.drv" \
                "$prefix/lib/wine/i386-unix/winewayland.so"
        fi
        ;;
    *) exit 1 ;;
esac
EOF
chmod 755 "$work/fake-bin/make"
cat >"$work/fake-bin/nm" <<'EOF'
#!/bin/sh
case "$*" in
    *"/i386-unix/secur32.so"*|*"/x86_64-unix/secur32.so"*)
        printf '00000000 D __wine_unix_call_funcs\n'
        ;;
    *) exit 1 ;;
esac
EOF
cat >"$work/fake-bin/strings" <<'EOF'
#!/bin/sh
case "$*" in
    *"/i386-unix/secur32.so"*)
        [ "${WINEOFFICE_TEST_MISSING_GNUTLS:-}" = i386 ] || printf 'libgnutls.so.30\n'
        ;;
    *"/x86_64-unix/secur32.so"*)
        [ "${WINEOFFICE_TEST_MISSING_GNUTLS:-}" = x86_64 ] || printf 'libgnutls.so.30\n'
        ;;
    *) exit 1 ;;
esac
EOF
chmod 755 "$work/fake-bin/nm" "$work/fake-bin/strings"
PATH="$work/fake-bin:$PATH" "$script_dir/build-stage.sh" \
    "$work/builds/build32" "$work/build-stage"
[ "$(cat "$work/build-stage/opt/wineoffice/bin/wine")" = wine32-loader ]
[ "$(cat "$work/build-stage/opt/wineoffice/bin/wine64")" = wine64-loader ]
[ -x "$work/build-stage/opt/wineoffice/bin/wineserver" ]
[ -f "$work/build-stage/opt/wineoffice/lib/wine/i386-windows/winewayland.drv" ]
[ -f "$work/build-stage/opt/wineoffice/lib/wine/i386-unix/winewayland.so" ]
[ -f "$work/build-stage/opt/wineoffice/lib/wine/x86_64-windows/winewayland.drv" ]
[ -f "$work/build-stage/opt/wineoffice/lib/wine/x86_64-unix/winewayland.so" ]

if WINEOFFICE_TEST_MISSING_GNUTLS=i386 PATH="$work/fake-bin:$PATH" \
    "$script_dir/build-stage.sh" "$work/builds/build32" "$work/build-stage-broken" \
    2>"$work/build-stage-error"; then
    printf 'Expected staged i386 Schannel without GnuTLS support to fail.\n' >&2
    exit 1
fi
grep -Fq 'i386 Schannel Unix module lacks GnuTLS support' "$work/build-stage-error"

if WINEOFFICE_TEST_MISSING_WAYLAND=i386 PATH="$work/fake-bin:$PATH" \
    "$script_dir/build-stage.sh" "$work/builds/build32" "$work/build-stage-wayland-broken" \
    2>"$work/build-stage-wayland-error"; then
    printf 'Expected a configured but missing i386 Wayland driver to fail staging.\n' >&2
    exit 1
fi
grep -Fq 'i386 Wayland driver is enabled but not installed' "$work/build-stage-wayland-error"

cat >"$work/builds/build32/Makefile" <<'EOF'
prefix = /opt/wineoffice
wine64dir = ../build64
DISABLED_SUBDIRS = dlls/winewayland.drv
EOF
WINEOFFICE_TEST_MISSING_WAYLAND=i386 PATH="$work/fake-bin:$PATH" \
    "$script_dir/build-stage.sh" "$work/builds/build32" "$work/build-stage-wayland-disabled"

"$bindir/wineoffice-office" apply office2007-32 office2007 >/dev/null
[ "$(wc -l <"$WINEOFFICE_TEST_LOG")" -eq 2 ]
grep -q "$prefix|reg add HKCU\\\\Software\\\\Wine\\\\DllOverrides /v riched20 /d native /f" "$WINEOFFICE_TEST_LOG"
grep -q "$prefix|reg add HKCU\\\\Software\\\\Wine\\\\DllOverrides /v usp10 /d native /f" "$WINEOFFICE_TEST_LOG"

: >"$WINEOFFICE_TEST_LOG"
"$bindir/wineoffice-office" apply office2010-32 office2010 >/dev/null
[ "$(wc -l <"$WINEOFFICE_TEST_LOG")" -eq 1 ]
grep -q "$work/prefixes/office2010|reg add HKCU\\\\Software\\\\Wine\\\\DllOverrides /v riched20 /d native /f" \
    "$WINEOFFICE_TEST_LOG"

"$bindir/wineoffice-prefix" debug office2007 richtext -- winword.exe >/dev/null 2>&1
trace=$(find "$work/prefixes/logs" -type f -name 'office2007-*.log' -print -quit)
[ -n "$trace" ]
grep -q 'WINEDEBUG=+timestamp,+pid,+tid,+seh,+richedit,+loaddll' "$trace"

WINEDEBUG=+msi "$bindir/wineoffice-prefix" debug office2010 installer -- msiexec /i setup.msi \
    >/dev/null 2>&1
trace=$(find "$work/prefixes/logs" -type f -name 'office2010-*.log' -print -quit)
grep -q 'WINEDEBUG=+msi' "$trace"

rm "$prefix/drive_c/Program Files/Office/usp10.dll"
: >"$WINEOFFICE_TEST_LOG"
if "$bindir/wineoffice-office" apply office2007-32 office2007 2>/dev/null; then
    printf 'Expected missing native DLL preflight to fail.\n' >&2
    exit 1
fi
[ ! -s "$WINEOFFICE_TEST_LOG" ]

printf 'Office profile helper tests passed.\n'
