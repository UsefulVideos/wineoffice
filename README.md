## INTRODUCTION

Wine is a program which allows running Microsoft Windows programs
(including DOS, Windows 3.x, Win32, and Win64 executables) on Unix.
It consists of a program loader which loads and executes a Microsoft
Windows binary, and a library (called Winelib) that implements Windows
API calls using their Unix, X11 or Mac equivalents.  The library may also
be used for porting Windows code into native Unix executables.

Wine is free software, released under the GNU LGPL; see the file
LICENSE for the details.

## WineOffice: isolated Wine build for Office testing

This repository builds Wine; it does not bundle Microsoft Office or provide
Office installers, licenses, or a guarantee that a particular Office release
works. WineOffice is installed in `/opt/wineoffice`, separate from WineHQ's
`wine` executable, libraries, and packages. Its user prefix defaults to
`$HOME/.wineoffice`, not `$HOME/.wine`. Native packages expose a distinct
`wineoffice` command and do not replace `/usr/bin/wine`.

The Office-specific scripts in `packaging/` manage separate prefixes and
diagnostic traces. They do not apply undocumented Office registry fixes or DLL
overrides automatically. Compatibility for legacy Office (including 1990s
releases, 16-bit and MSI installers), Office 2021, Office 2026, and
Click-to-Run releases must be
tested for the exact build, architecture, installer, and host distribution.
No Office release is certified by WineOffice. The AppDB evidence summary and
reproducible test targets in
[docs/office-appdb-matrix.md](./docs/office-appdb-matrix.md) are not a
WineOffice test certification. Modern Click-to-Run setup and licensing may
have requirements that Wine does not implement.

Office LTSC 2024 was tested with Microsoft's ODT 16.0.20527.20150 and the
`ProPlus2024Volume` / `PerpetualVL2024` configuration. The ODT downloads its
payload when the 32-bit Secur32 module has GnuTLS support. A later `/configure`
retry, with rebuilt MSXML modules temporarily installed in both prefix
architectures, reported successful `OfficeVirtRegistration`, but failed during
`InstallTaskIntegrateinstall` at `Licenses Installation` with `0x80000100`
(ODT error `17002`). An earlier attempt had failed during App-V registration
(`30175`, `OISVAPI::ConfigurePackage`, `0x80070057`); the retries do not prove
that the MSXML parser change caused App-V registration to succeed. The exact
cause of the later licensing-stage error remains under investigation. Office
2024 is therefore not yet confirmed installable or runnable with WineOffice;
WineOffice does not bypass Microsoft licensing or activation.

### Build out of tree

Install Wine's normal build dependencies first. On Debian/Ubuntu, begin with
the toolchain and common development packages below, then install any optional
dependencies reported missing by `configure` and the 32-bit development
libraries required by the chosen architecture:

```
sudo apt build-dep wine
sudo dpkg --add-architecture i386
sudo apt update
sudo apt install build-essential gcc-multilib g++-multilib flex bison \
    pkg-config libgnutls28-dev libgnutls28-dev:i386 \
    libx11-dev libx11-dev:i386 libxext-dev:i386 \
    libxfixes-dev:i386 libxcursor-dev:i386 libxi-dev:i386 \
    libxrandr-dev:i386 libxrender-dev:i386 libxinerama-dev:i386 \
    libxcomposite-dev:i386 libxdamage-dev:i386 libxkbfile-dev:i386 \
    libxres-dev:i386 libxxf86vm-dev:i386 libfreetype-dev:i386
```

The exact package names and optional dependencies vary by distribution; see
the upstream [Wine build guide](https://gitlab.winehq.org/wine/wine/-/wikis/Building-Wine)
and `./configure --help`. Keep the source checkout separate from the build
directory:

```
mkdir -p ~/wineoffice-build
cd ~/wineoffice-build
~/wineoffice/configure --prefix=/opt/wineoffice
make -j"$(nproc)"
```

On x86_64, a 32-bit build needs the distribution's multilib toolchain and
libraries. For a WoW64 build that includes both x86 architectures, configure
an independent build tree with
`--enable-archs=i386,x86_64`; follow `configure --help` and the Wine build
guide for the required MinGW compilers and dependencies. Keep different
architecture configurations in separate out-of-tree build directories.
`WINEARCH=win32` or `win64` selects a new prefix's architecture; it does not
change the architecture of an already-created prefix or add missing build
support. Win16 applications additionally require a compatible 32-bit x86
build and Win16 support.

For a direct install under `/opt/wineoffice`:

```
sudo make -C ~/wineoffice-build install
sudo ~/wineoffice/packaging/install-launchers.sh /opt/wineoffice
sudo ~/wineoffice/packaging/install-local-launcher.sh install
```

To omit the optional `/usr/local/bin/wineoffice` symlink, skip the last
command and call `/opt/wineoffice/bin/wineoffice` directly. The symlink helper
refuses to replace an unrelated file. Remove its link with
`sudo ~/wineoffice/packaging/install-local-launcher.sh remove`.
The optional link exposes `wineoffice`; to use helper commands such as
`wineoffice-prefix` and `wineoffice-office` by their short names, add the
installation's `bin` directory to the current shell's path:

```
export PATH="/opt/wineoffice/bin:$PATH"
```

Alternatively, invoke each helper by its full `/opt/wineoffice/bin/...` path.
Build files should stay in `~/wineoffice-build` (or `build/`), both ignored by
Git.

`wineoffice-cfg` and `wineoffice-boot` are launcher aliases: they run
`winecfg.exe` and `wineboot.exe` from the installed `lib/wine/*-windows`
directory through Wine, rather than looking for native commands in `bin/`.
They inherit an explicitly set `WINEPREFIX`, or default to `$HOME/.wineoffice`.
The launcher creates the prefix directory if it is missing; use
`wineoffice-prefix create` or run `wineoffice-boot` to initialize a new prefix
before starting an Office installer.
`wineoffice-server` calls the native `wineserver` executable in `bin/`, and
`wineoffice64` uses `bin/wine64` when present, otherwise `bin/wine`. The main
`wineoffice` wrapper selects `wine64` for an initialized 64-bit prefix, and
honors `WINEARCH=win64` while initializing a new one. In a split 32/64-bit
build, staging installs the 64-bit tree first, retains its loader as
`bin/wine64`, then adds the 32-bit files.
`wineoffice-prefix` and `wineoffice-office` are installed helper scripts that
use these launchers for prefix creation and Office operations.

### VS Code build task

Open this checkout as the VS Code workspace and press `Ctrl+Shift+B` to run
**WineOffice: publish/update release packages**. It requires a clean worktree
whose current commit is pushed to its upstream branch. The task derives a
tag from the Wine version and commit (`wineoffice-<version>-<commit>`), creates
and publishes that release if needed, or rebuilds assets for that same tag.
GitHub Actions builds and uploads the DEB, RPM, Arch `.pkg.tar.zst`, Snap,
Flatpak, AppImage, and a Linux x86_64 pre-compiled binary archive
(`wineoffice-<version>-linux-x86_64-binaries.tar.zst`). DEB and RPM packages
are built in Ubuntu and Fedora containers, respectively; Arch uses an Arch
container. Flatpak, AppImage, Snap, and archives are built natively on Ubuntu
runners. The task waits for the workflow and verifies the requested assets.
This publishes a public GitHub Release; run it only when the pushed commit is
ready for release.

To compile locally without publishing, run **Tasks: Run Task** and select
**WineOffice: fast MSXML compile**. For a local two-architecture build and
package staging, select **WineOffice: incremental full build and packages**.
To force a clean local rebuild, select **WineOffice: clean full build and
packages**; this sets `WINEOFFICE_CLEAN_BUILD=1`. The local full-build tasks
use `make -j"$(nproc)"` by default, configurable with `WINEOFFICE_JOBS`,
stage under `~/wineoffice-build/stage`, and write packages to
`~/wineoffice-build/dist`. They do not install to `/opt/wineoffice`.

The local full build creates pre-compiled tar.zst and tar.xz archives and attempts
AppImage, Snap, Flatpak, RPM, DEB, and Arch packages. It prints a clear skip
message when a packaging tool is missing; failures from installed tools stop
the task. The release task uses CI packaging environments and fails if any
requested release format is missing.

`.vscode/c_cpp_properties.json` uses the build64
`compile_commands.json` database and MinGW's 16-bit `wchar_t` settings, so
IntelliSense receives target-correct types and compiler flags. The fast build
generates the IDL headers that were missing in diagnostics (`wtypes.h`,
`objsafe.h`, `docobj.h`, `dispex.h`, and `msxml6.h`). If VS Code continues
showing stale include errors afterward, run **C/C++: Reset IntelliSense
Database** from the Command Palette.

The release task does not stage, commit, or push source changes. Run
**WineOffice: stage repository changes for review** explicitly to execute
`git add -A` and inspect the staged diff; ignored build outputs, package
archives, and prefix directories remain excluded by `.gitignore`. Review,
commit, and push source changes before publishing. **WineOffice: inspect
repository and release state** shows branch/remotes and recent tags. Manual
workflow dispatch builds without publishing unless release inputs are given.

### Isolated Office prefixes and diagnostics

Create one prefix per product/version. Use `win32` for a 32-bit Office build
and `win64` for a 64-bit build; on WoW64, `win64` prefixes can run 32-bit
programs only when that build supports both architectures:

```
wineoffice-prefix create office-2003 win32
wineoffice-prefix create office-2010 win32
wineoffice-prefix create office-2021 win64
wineoffice-prefix run office-2003 -- start /unix /path/to/setup.exe
wineoffice-prefix run office-2021 -- start /unix /path/to/setup.exe
```

`wineoffice-prefix` is installed in `/opt/wineoffice/bin`. If the optional
command link is not installed, invoke it by its full path. The default wrapper
uses `$HOME/.wineoffice`; `wineoffice-prefix` stores named prefixes underneath
that directory. A caller-provided `WINEPREFIX` always takes precedence for
direct `wineoffice` calls. `wineoffice-prefix create` completes initial
`wineboot` setup before returning; let it finish before launching Office setup,
especially Click-to-Run. Prefixes are independent from WineHQ Wine.

Use the installer included with the Office media (for example, an MSI through
`wineoffice msiexec /i ...`) and retain the appropriate Microsoft license.
When a specific application needs a native DLL, first install it from a
legitimate source and test in a disposable prefix. DLL overrides are
application/version-specific; do not copy random DLLs into Wine's install
tree. AppDB-backed profiles and their evidence are documented in
[docs/office-appdb-matrix.md](./docs/office-appdb-matrix.md). For example,
an override can be set for one prefix with:

```
WINEPREFIX="$HOME/.wineoffice/office-2010" \
    wineoffice reg add 'HKCU\Software\Wine\DllOverrides' \
    /v riched20 /d native /f
```

The same registry mechanism applies to components such as `msxml` or VC
runtimes, but no override is recommended globally. Use `winetricks` only for
components it can legally obtain and whose effect you understand. The
`wineoffice-office` helper applies only the Office 2007/2010 RichEdit presets
reported by AppDB, per named prefix, and only after the matching DLL is
present:

```
wineoffice-office profiles
wineoffice-office show office2007-32
wineoffice-office apply office2007-32 office-2007
```

`wineoffice-prefix debug` supports `installer`, `richtext`, `interop`, and
`clicktorun` trace profiles. For example:

```
wineoffice-prefix debug office-2010 installer -- msiexec /i /path/to/setup.msi
wineoffice-prefix debug office-2007 richtext -- winword.exe
wineoffice-prefix debug office-365 clicktorun -- setup.exe /configure configuration.xml
```

The helper writes traces under `$HOME/.wineoffice/logs/`. A caller-provided
`WINEDEBUG` takes precedence over a preset. For ordinary launches, standard
Wine variables such as `WINEPREFIX`, `WINEDLLPATH`, and `LD_LIBRARY_PATH`
remain available.

#### Native Wayland

WineOffice includes Wine's native Wayland driver when Wayland development
libraries are available for the relevant architecture. Multilib builds need
both the 64-bit and 32-bit Wayland development libraries to support 32-bit
windows under WoW64. Packaging checks that a configured driver was actually
installed for each architecture.

The default driver preference is `mac,x11,wayland`. On a Wayland desktop with
XWayland available, Wine therefore usually chooses X11/XWayland. To select
native Wayland for one prefix, with all applications in that prefix closed:

```
prefix="$HOME/.wineoffice/office-2024"
WINEPREFIX="$prefix" wineoffice reg add 'HKCU\Software\Wine\Drivers' \
    /v Graphics /d wayland /f
WINEPREFIX="$prefix" wineoffice-server -k
WINEPREFIX="$prefix" wineoffice /path/to/setup.exe
```

Remove the `Graphics` value and restart the prefix's wineserver to return to
the default driver selection:

```
WINEPREFIX="$prefix" wineoffice reg delete 'HKCU\Software\Wine\Drivers' /v Graphics /f
WINEPREFIX="$prefix" wineoffice-server -k
```

Wayland support does not currently imply full DirectComposition support.
`dlls/dcomp/device.c` still has unimplemented device-creation entry points;
this is a plausible contributor to black or partially painted modern Office
windows, but screenshots alone do not establish the cause. Capture
`WINEDEBUG=+dcomp,+waylanddrv` output from a failing setup to distinguish
DirectComposition failures from Wayland/backend issues.
On the tested KDE compositor, the driver connects but reports that the
optional `zwlr_data_control_manager_v1` protocol is unavailable; clipboard
integration may therefore be limited, independently of window rendering.

### MSXML implementation and focused tests

The `msxml4.dll` and `msxml6.dll` modules forward class creation to the shared
`msxml3.dll` implementation, so common DOM fixes live in `dlls/msxml3/` and
are exercised through version-specific tests. `IXMLDOMDocument3::importNode`
was an explicit `E_NOTIMPL`; it now imports supported DOM nodes into the
destination document, copies element attributes, and honors deep versus
shallow child copying. Regression coverage is in
`dlls/msxml6/tests/domdoc.c`.

AppDB reports summarized in
[docs/office-appdb-matrix.md](./docs/office-appdb-matrix.md) describe
Office-version and component-specific behavior, but none identifies
`importNode` as the root cause of those results. This implementation closes a
real MSXML API gap; it is not evidence that it fixes a particular Office
installer or makes Office 1990–2026 compatible.

Schema-cache XML is returned as a Unicode BSTR and converted to UTF-8 before
being parsed. `create_xmldoc_for_text()` now tells libxml the actual byte
encoding, rather than allowing a stale XML declaration to reinterpret it. The
schema regression test checks a non-ASCII enumeration value through validation.
This fixes a specific parser ambiguity; it does not establish that it resolves
the Office Click-to-Run failure.

After configuring a local build, build and run the focused MSXML 6 DOM test
from Wine's out-of-tree build directory:

```
make -C ~/wineoffice-build/build32 dlls/msxml6/tests/i386-windows/domdoc.ok
make -C ~/wineoffice-build/build64 dlls/msxml6/tests/x86_64-windows/domdoc.ok
```

### Build packages

All package recipes consume a staged install tree. Build the tree once from an
out-of-tree build configured with `--prefix=/opt/wineoffice`:

```
mkdir -p ~/wineoffice-build
cd ~/wineoffice-build
~/wineoffice/configure --prefix=/opt/wineoffice
make -j"$(nproc)"
mkdir -p ~/wineoffice-stage
~/wineoffice/packaging/build-stage.sh ~/wineoffice-build ~/wineoffice-stage
```

The staging directory must be empty. It is not the source tree and does not
install anything onto the host. Choose an output directory, such as
`~/wineoffice-dist`, and run the relevant recipe:

```
mkdir -p ~/wineoffice-dist
~/wineoffice/packaging/tarball/build.sh ~/wineoffice-build ~/wineoffice-dist zst
~/wineoffice/packaging/tarball/build.sh ~/wineoffice-build ~/wineoffice-dist xz
~/wineoffice/packaging/appimage/build.sh ~/wineoffice-stage ~/wineoffice-dist
~/wineoffice/packaging/snap/build.sh ~/wineoffice-stage ~/wineoffice-dist
~/wineoffice/packaging/flatpak/build.sh ~/wineoffice-stage ~/wineoffice-dist
~/wineoffice/packaging/rpm/build.sh ~/wineoffice-stage ~/wineoffice-dist
~/wineoffice/packaging/debian/build.sh ~/wineoffice-stage ~/wineoffice-dist
~/wineoffice/packaging/arch/build.sh ~/wineoffice-stage ~/wineoffice-dist
```

The GitHub Actions workflow builds the 32/64-bit Wine tree and creates all
package formats when a GitHub Release is published. Use its manual dispatch
to validate packaging without publishing. If only a packaging job needs a
retry, pass the successful build run's `build_run_id` to reuse its
`wineoffice-build-products` artifact (retained for two days) instead of
rebuilding Wine. In forks, release assets are uploaded to the repository that
owns the release; Arch metadata defaults to `UsefulVideos/wineoffice` for local
builds and follows `GITHUB_REPOSITORY` in Actions.

Install the corresponding packaging tools (`zstd`, `appimagetool`,
`snapcraft`, `flatpak-builder`, `rpmbuild`, `dpkg-deb`, or Arch `makepkg`).
The pre-compiled binary archive contains the built `/opt/wineoffice` tree,
`INSTALL.sh`, `UNINSTALL.sh`, and this README; its installer requires root to
copy files under `/opt`. Extract it and run the installer with:

```
mkdir -p ~/wineoffice-package
tar --zstd -xf wineoffice-*-linux-*-binaries.tar.zst -C ~/wineoffice-package
cd ~/wineoffice-package
sudo ./INSTALL.sh
```

`sudo ./UNINSTALL.sh` removes only the marked `/opt/wineoffice` installation
after confirmation; it leaves user prefixes alone. RPM, DEB, and Arch packages
place the payload under `/opt/wineoffice` and provide `/usr/bin/wineoffice`,
never `/usr/bin/wine`. The tarball offers `/usr/local/bin/wineoffice` when no
conflicting path exists. After installing the Flatpak bundle, launch it with
`flatpak run org.wineoffice.WineOffice`.

AppImage, Snap, and Flatpak recipes are experimental packaging scaffolding.
They collect the `/opt/wineoffice` tree inside each format, but must be
validated on each target platform: Wine may depend on host graphics/audio
libraries, and its configured install prefix, runtime, and sandbox permissions
can affect relocation. Snap uses classic confinement; Flatpak has a limited
permission set and may need changes for a given desktop. These recipes are not
claims that the formats are self-contained or that a given Office installer
works. Native RPM/DEB/Arch packages likewise require the host's runtime
libraries. The DEB and Arch recipes provide baseline dependencies; add package
dependencies for optional libraries enabled in the build on the target
distribution.


## QUICK START

From an out-of-tree build directory, configure the separate WineOffice prefix
and build:

```
mkdir -p ~/wineoffice-build
cd ~/wineoffice-build
~/wineoffice/configure --prefix=/opt/wineoffice
make
```

Install the build and its named launchers:

```
sudo make install
sudo ~/wineoffice/packaging/install-launchers.sh /opt/wineoffice
sudo ~/wineoffice/packaging/install-local-launcher.sh install
```

Or run it without installing:

```
/path/to/wineoffice-build/wine notepad
```

Installed programs can be run with `wineoffice program`. See the prefix,
packaging, and troubleshooting sections below.


## REQUIREMENTS

To compile and run Wine, you must have one of the following:

- Linux version 2.6.22 or later
- FreeBSD 12.4 or later
- Solaris x86 9 or later
- NetBSD-current
- macOS 10.15 or later (for x86_64), or macOS 27 (for ARM64)

As Wine requires kernel-level thread support to run, only the operating
systems mentioned above are supported.  Other operating systems which
support kernel threads may be supported in the future.

**FreeBSD info**:
  See https://wiki.freebsd.org/Wine for more information.

**Solaris info**:
  You will most likely need to build Wine with the GNU toolchain
  (gcc, gas, etc.). Warning : installing gas does *not* ensure that it
  will be used by gcc. Recompiling gcc after installing gas or
  symlinking cc, as and ld to the gnu tools is said to be necessary.

**NetBSD info**:
  Make sure you have the USER_LDT, SYSVSHM, SYSVSEM, and SYSVMSG options
  turned on in your kernel.

**macOS info**:
  You need Xcode/Xcode Command Line Tools or Apple cctools.

**Supported file systems**:
  Wine should run on most file systems. A few compatibility problems
  have also been reported using files accessed through Samba. Also,
  NTFS does not provide all the file system features needed by some
  applications.  Using a native Unix file system is recommended.

**Basic requirements**:
  You need to have the X11 development include files installed
  (called xorg-dev in Debian and libX11-devel in Red Hat).
  Of course you also need make (most likely GNU make).
  You also need flex version 2.5.33 or later and bison.

**Optional support libraries**:
  Configure will display notices when optional libraries are not found
  on your system. See https://gitlab.winehq.org/wine/wine/-/wikis/Building-Wine
  for hints about the packages you should install. On 64-bit
  platforms, you have to make sure to install the 32-bit versions of
  these libraries.


## COMPILATION

Use an out-of-tree build for WineOffice:

```
mkdir -p ~/wineoffice-build
cd ~/wineoffice-build
~/wineoffice/configure --prefix=/opt/wineoffice
make
```

This builds Wine's `wine` executable and support libraries under a
configuration that installs separately in `/opt/wineoffice`. The
`wineoffice` wrapper selects those files and defaults to an isolated user
prefix.
The library "libwine" ("Winelib") can be used to compile and link
Windows source code under Unix.

To see compile configuration options, do `./configure --help`.

For more information, see https://gitlab.winehq.org/wine/wine/-/wikis/Building-Wine


## SETUP

Once built, `sudo make install` installs under the configured
`/opt/wineoffice` prefix. Do not configure this build with `/usr` or
`/usr/local`; it should coexist with WineHQ's packages. Install the optional
`/usr/local/bin/wineoffice` link as described above, then use
`wineoffice-cfg` to run the configuration tool.


## RUNNING PROGRAMS

When invoking Wine, you may specify the entire path to the executable,
or a filename only.

For example, to run Notepad with the default isolated prefix:

```
wineoffice notepad            (using the search Path as specified in
wineoffice notepad.exe         the registry to locate the file)

wineoffice c:\\windows\\notepad.exe      (using DOS filename syntax)

wineoffice ~/.wineoffice/drive_c/windows/notepad.exe  (using Unix filename syntax)

wineoffice notepad.exe readme.txt          (calling program with parameters)
```

Wine is not perfect, so some programs may crash. If that happens you
will get a crash log that you should attach to your report when filing
a bug.


## GETTING MORE INFORMATION

- **WWW**: A great deal of information about Wine is available from WineHQ at
	https://www.winehq.org/ : various Wine Guides, application database,
	bug tracking. This is probably the best starting point.

- **FAQ**: The Wine FAQ is located at https://gitlab.winehq.org/wine/wine/-/wikis/FAQ

- **Wiki**: The Wine Wiki is located at https://gitlab.winehq.org/wine/wine/-/wikis/

- **Gitlab**: Wine development is hosted at https://gitlab.winehq.org

- **Mailing lists**:
	There are several mailing lists for Wine users and developers; see
	https://gitlab.winehq.org/wine/wine/-/wikis/Forums for more
	information.

- **Bugs**: Report bugs to Wine Bugzilla at https://bugs.winehq.org
	Please search the bugzilla database to check whether your
	problem is already known or fixed before posting a bug report.

- **IRC**: Online help is available at channel `#WineHQ` on irc.libera.chat.
