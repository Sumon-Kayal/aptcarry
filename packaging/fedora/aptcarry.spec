# SPDX-License-Identifier: GPL-3.0-or-later
# This experimental package uses the upstream Vala makefiles, which do not
# generate a complete RPM debug-source tree. Do not emit empty debug RPMs.
%global debug_package %{nil}
Name: aptcarry
Version: %{aptcarry_version}
Release: 1%{?dist}
Summary: AptCarry system migration utility with GTK frontend (experimental)
License: GPL-3.0-or-later
URL: https://github.com/Sumon-Kayal/aptcarry
Source0: aptcarry-source.tar.gz
ExclusiveArch: x86_64
BuildRequires: gcc, make, pkgconf-pkg-config, vala, glib2-devel, libgee-devel, json-glib-devel, gtk3-devel, vte291-devel, python3
Requires: python3, bash, coreutils, findutils, grep, gawk, util-linux, tar, gzip, xz, pv, rsync, polkit, librsvg2, fontconfig, dconf, cronie, shadow-utils, wget, gnupg2, 7zip, which

%description
System migration utility with GTK and command-line interfaces.
Experimental Fedora build; repository and package-cache migration are disabled.

%prep
%setup -q -n aptcarry-source

%build
make

%check
python3 -m unittest discover -s tests -v

%install
make DESTDIR=%{buildroot} install

%files
%license LICENSE
%doc AUTHORS README.md docs debian/copyright
%{_bindir}/aptcarry
%{_bindir}/aptcarry-gtk
%{_datadir}/aptcarry/
%{_datadir}/aptcarry-gtk/
%{_datadir}/applications/aptcarry-gtk.desktop
%{_datadir}/pixmaps/aptcarry-gtk.svg
%{_datadir}/polkit-1/actions/org.aptcarry.pkexec.policy
