Name:           __PACKAGE_NAME__
Version:        __RPM_VERSION__
Release:        __RPM_RELEASE__%{?dist}
Summary:        WorkBuddy AI for Linux
License:        MIT
ExclusiveArch:  __ARCH__
%global __requires_exclude_from ^/opt/__PACKAGE_NAME__/.*$
%global __provides_exclude_from ^/opt/__PACKAGE_NAME__/.*$

Requires:       alsa-lib, at-spi2-atk, atk, cairo, cups-libs, dbus-libs, mesa-libgbm, glib2, gtk3, libdrm, libX11, libXcomposite, libXdamage, libXext, libXfixes, libxkbcommon, libXrandr, nspr, nss, pango, ripgrep, xdg-utils

%description
Community-built Linux package generated locally from an authorized WorkBuddy AI
macOS DMG. It contains the converted Electron application and bundled WorkBuddy
CLI resources. Upstream update behavior remains controlled by WorkBuddy.

%install
mkdir -p %{buildroot}
cp -a "__RPM_STAGING_DIR__/." "%{buildroot}/"

%files
%defattr(-,root,root,-)
/opt/__PACKAGE_NAME__/
/usr/bin/__PACKAGE_NAME__
/usr/share/applications/__PACKAGE_NAME__.desktop
/usr/share/icons/hicolor/256x256/apps/__PACKAGE_NAME__.png

%post
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi

%postun
if [ "$1" -eq 0 ] && command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi

%changelog
* Wed Aug 12 2026 WorkBuddy AI for Linux Maintainers <maintainers@workbuddy-linux.invalid>
- Initial RPM package
