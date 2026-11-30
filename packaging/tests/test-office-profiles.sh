#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM

bindir=$work/install/bin
prefix=$work/prefixes/office2007
mkdir -p "$bindir" "$prefix/drive_c/Program Files/Office" "$work/prefixes/office2010/drive_c/Office"
mkdir -p "$work/staged/bin"
touch "$work/staged/bin/wine"
chmod 755 "$work/staged/bin/wine"
"$script_dir/install-launchers.sh" "$work/staged"
[ -x "$work/staged/bin/wineoffice-office" ]
cmp "$script_dir/office/wineoffice-office" "$work/staged/bin/wineoffice-office"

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
