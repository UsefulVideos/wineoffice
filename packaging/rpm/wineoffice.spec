Name:           wineoffice
Version:        %{?wineoffice_version}%{!?wineoffice_version:1.0}
Release:        1%{?dist}
Summary:        Isolated Wine runtime for Office application testing
License:        LGPL-2.1-or-later
Source0:        wineoffice-root.tar.xz

%description
WineOffice is a separately installed Wine fork for testing Windows applications.
Office compatibility depends on the application version and is not guaranteed.

%prep

%build

%install
mkdir -p %{buildroot}
tar -xJf %{SOURCE0} -C %{buildroot}
mkdir -p %{buildroot}%{_bindir}
ln -s /opt/wineoffice/bin/wineoffice %{buildroot}%{_bindir}/wineoffice

%files
/opt/wineoffice
%{_bindir}/wineoffice
