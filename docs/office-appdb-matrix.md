# Microsoft Office compatibility evidence and test plan

This is a summary of public Wine AppDB reports, not a WineOffice test
certification. AppDB entries are user-submitted, may be old or contradictory,
and often combine installer success with application behavior. Ratings and
report counts can change as new reports are added. No Office installer,
license, or compatibility guarantee is included with WineOffice.
No Microsoft Office installer or application was run as part of these code
changes; the commands below are reproducible test targets, not claimed
successes.

## Suite installer results

The [Office suite AppDB entry](https://appdb.winehq.org/objectManager.php?sClass=application&iId=31)
lists these results. The ratings below describe the suite entry's submitted
tests; they do not prove that every application in the suite works.

| Office release / entry | AppDB summary | Important limits |
| --- | --- | --- |
| Office 95 | Gold, 4 reports | Old reports; architecture and individual applications are not consistently identified. |
| Office 97 | Gold, 21 reports | Old reports; do not infer support for every installer or host. |
| Office 2000 | Silver, 32 reports | A suite rating is not an application-by-application result. |
| Office XP | Platinum, 34 reports | Reports span different Wine versions and configurations. |
| Office 2003 | Platinum, 54 reports | Reports span different Wine versions and configurations. |
| Office 2007 | Platinum, 98 reports | A recent Word report still describes app-specific workarounds; see below. |
| Office 2010 x86 / x64 | Gold, 100 reports / Garbage, 17 reports | Do not mix the 32-bit and 64-bit results. Word launch reports conflict. |
| Office 2013 x86 / x64 | Silver / Gold | Results differ by architecture and do not establish that all suite apps work. |
| Office 2016 x86 / x64 | Silver / Bronze | Some positive component reports are several years old. |
| Office 2019 Home Use Program | Silver, 5 reports | A narrow edition/installer entry, not a general Office 2019 or Click-to-Run result. |
| Office 2021 Pro Plus | Garbage, 3 reports | Very small sample; no positive result can be inferred for other editions. |
| Microsoft 365 | Sparse and dated reports | Not evidence of current Click-to-Run support. |

The Office suite entry did not list Office 2024 or Office 2026 versions when
reviewed. That is not proof that no report exists elsewhere on AppDB, and it
is not evidence that these releases work. Treat both as unverified.
The linked suite entry's listed releases begin at Office 95; it does not
provide evidence for Office 4.x or earlier 1990s releases.

## Application reports and reported workarounds

Installer results and component-application results are separate evidence.
For example, the [Word AppDB entry](https://appdb.winehq.org/objectManager.php?sClass=application&iId=10)
contains reports that differ from the suite installer summary.

| Application/report | Submitted result | Interpretation |
| --- | --- | --- |
| Office 2007 Word, [report](https://appdb.winehq.org/objectManager.php?sClass=version&iId=12811) | A September 2025 report on Ubuntu 24.04 with Wine 10.14-staging reports install and use with workarounds. Notes describe native `riched20` for PowerPoint and native `usp10` for Word formulas, and recommend a separate 32-bit prefix and Windows XP mode. | This is one configuration. The `office2007-32` helper exposes the reported overrides only after confirming Office-provided DLLs are in that prefix. It does not set Windows version or promise success. |
| Office 2010 32-bit Word, [report](https://appdb.winehq.org/objectManager.php?sClass=version&iId=22248) | An April 2025 report on Ubuntu 24.04 with Wine 10.5 says installation succeeded but Word did not start and part of the desktop hung. Older reports describe successful use. | Conflicting results. The report's native `riched20` note is available as a per-prefix preset; it is not proof that Word will launch. |
| Office 2016 Word, [report](https://appdb.winehq.org/objectManager.php?sClass=version&iId=34964) | A positive report dates to Wine 5.0 in 2020. Notes mention language/RTL issues and historical Windows-version, `riched20`, and `dotnet20` workarounds. | Too old to treat as a current recommendation. WineOffice does not automatically apply these changes. |
| Microsoft 365 Word, [report](https://appdb.winehq.org/objectManager.php?sClass=version&iId=42320) | The latest report reviewed is from September 2024, Ubuntu 24.04/Wine 9.16, rated Garbage and described as not installable. | One dated report is not a current exhaustive test, but it does not support a claim of working modern Click-to-Run. User-described file copying and registry changes are unverified and are not automated here. |

The Office 2019 Home Use Program and Office 2021 Pro Plus rows above are
installer-entry summaries, not evidence that Word, Excel, PowerPoint, updates,
activation, or licensing services work. AppDB's Office suite entry currently
has no dependable positive test basis for Office 2026.

### Relationship to the MSXML change

The cited AppDB reports do not identify MSXML or `IXMLDOMDocument3::importNode`
as the cause of their Office failures. They are not evidence that implementing
this method resolves an Office 2010 hang, a Microsoft 365 installation
failure, or any other reported result. The separate code finding is that
MSXML 6 exposed `importNode` as an explicit `E_NOTIMPL`; the shared
[MSXML DOM implementation](../dlls/msxml3/domdoc.c) now handles element,
attribute, text, CDATA, processing-instruction, comment, and document-fragment
imports, including element attributes and deep/shallow copying. The regression
test is in [the MSXML 6 DOM tests](../dlls/msxml6/tests/domdoc.c). This is
conformance work, not an AppDB-derived workaround.

## Reproducible WineOffice test targets

Run each case in a fresh prefix, record the WineOffice source commit/build
configuration, Wine version, host distribution, Office media/edition and
architecture, and distinguish installation from first launch and later
application use. Do not reuse a prefix between Office releases. Keep logs
private before sharing them; they can contain usernames, paths, and document
or license metadata.

### Office 2007 x86: installer, Word, and PowerPoint

Use licensed 32-bit media and a 32-bit prefix:

```sh
wineoffice-prefix create office2007-32 win32
wineoffice-prefix debug office2007-32 installer -- \
    start /unix /path/to/Office2007/setup.exe
```

After installation, the helper can apply only the two DLL overrides reported
for Office 2007, and only if both DLLs are already present in this prefix:

```sh
wineoffice-office show office2007-32
wineoffice-office apply office2007-32 office2007-32
wineoffice-prefix debug office2007-32 richtext -- winword.exe
wineoffice-prefix debug office2007-32 richtext -- powerpnt.exe
```

The report's Windows XP setting is not applied automatically. If testing it,
set it for this prefix only with
`WINEPREFIX="$HOME/.wineoffice/office2007-32" wineoffice-cfg`.
Record install completion, each app's first launch, and any workaround
separately.

### Office 2010 x86: installer and Word launch

Use a new 32-bit prefix. Retail media may use a `setup.exe` bootstrapper and
not expose one standalone MSI; use the installer format actually supplied by
the licensed edition.

```sh
wineoffice-prefix create office2010-32 win32
wineoffice-prefix debug office2010-32 installer -- \
    start /unix /path/to/Office2010/setup.exe
wineoffice-office apply office2010-32 office2010-32
wineoffice-prefix debug office2010-32 richtext -- winword.exe
```

If the media contains an MSI, run that MSI with `msiexec /i` under the same
`installer` profile. Report whether setup completed and whether Word launched
as separate outcomes; the cited AppDB Word reports conflict.

### Office 2021 / Microsoft 365 Click-to-Run baseline

This is a diagnostic baseline, not a supported-install recipe. Use only
licensed media and a separate 64-bit prefix on a build that supports the
requested architecture. Put the Office Deployment Tool files and its
configuration inside that prefix, then run the licensed setup/configuration
command. For example, adapt the paths to the files you have:

```sh
wineoffice-prefix create office365-64 win64
wineoffice-prefix debug office365-64 clicktorun -- \
    start /unix "$HOME/.wineoffice/office365-64/drive_c/ODT/setup.exe" \
    /configure 'C:\ODT\configuration.xml'
```

Record whether the bootstrapper starts, downloads, installs, activates, and
launches an Office app; these are distinct stages. Do not copy installed
Office files from Windows or bypass activation/licensing as a substitute for
a reproducible installation. Repeat separately for an Office 2021 edition
and a Microsoft 365 edition if available. There is no 2026 AppDB result to
use as a positive baseline.

For legacy media with a 16-bit installer/launcher, use a compatible i386
Wine build and verify that the build has Win16 support; a `win32` prefix alone
cannot add Win16 support to a build that lacks it. Use the README's
out-of-tree architecture build instructions and never share prefixes between
32-bit and 64-bit cases.

## Diagnostic profiles

`wineoffice-prefix debug NAME PROFILE -- COMMAND` records a timestamped log
under `$HOME/.wineoffice/logs/`:

| Profile | Focus |
| --- | --- |
| `installer` | MSI, SetupAPI, DLL loading, and exceptions |
| `richtext` | RichEdit, DLL loading, and exceptions |
| `interop` | OLE/RPC, MSXML, DLL loading, and exceptions |
| `clicktorun` | WinHTTP/WinINet, RPC/OLE, MSXML, CLR loading, and exceptions |

An explicitly set `WINEDEBUG` overrides the profile. Use the narrowest
profile that captures the failure and report the command, exit result, and
relevant log excerpt rather than treating a large trace as a compatibility
result.
