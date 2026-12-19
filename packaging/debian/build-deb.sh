#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILD_DIR="${TGA_BUILD_DIR:-$ROOT/out/Release}"
DIST_DIR="${TGA_DIST_DIR:-$ROOT/dist}"
WORK_DIR="$(mktemp -d)"
STAGE="$WORK_DIR/stage"

cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

TELEGRAM="$BUILD_DIR/Telegram"
HELPER="$BUILD_DIR/TelegramHelpers/TelegramWidgetHelper"

for file in "$TELEGRAM" "$HELPER"; do
  if [[ ! -x "$file" ]]; then
    echo "Required executable not found: $file" >&2
    exit 1
  fi
done

mkdir -p \
  "$STAGE/DEBIAN" \
  "$STAGE/opt/tga/TelegramHelpers" \
  "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" \
  "$STAGE/usr/share/dbus-1/services" \
  "$STAGE/usr/share/metainfo" \
  "$STAGE/usr/share/icons/hicolor/symbolic/apps" \
  "$WORK_DIR/debian"

install -m 0755 "$TELEGRAM" "$STAGE/opt/tga/Telegram"
install -m 0755 "$HELPER" "$STAGE/opt/tga/TelegramHelpers/TelegramWidgetHelper"

cat > "$STAGE/usr/bin/tga" <<'LAUNCHER'
#!/bin/sh
set -eu
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
exec /opt/tga/Telegram -workdir "$DATA_HOME/TelegramAccess" "$@"
LAUNCHER
chmod 0755 "$STAGE/usr/bin/tga"

cat > "$STAGE/usr/share/applications/io.github.r1bqe.tga.desktop" <<'DESKTOP'
[Desktop Entry]
Name=Telegram Access
Comment=Accessible Telegram desktop client
TryExec=/usr/bin/tga
Exec=/usr/bin/tga -- %U
Icon=io.github.r1bqe.tga
Terminal=false
StartupWMClass=TelegramDesktop
Type=Application
Categories=Chat;Network;InstantMessaging;Qt;
MimeType=x-scheme-handler/tg;x-scheme-handler/tonsite;x-scheme-handler/ton;
Keywords=tg;chat;im;messaging;messenger;accessibility;
Actions=quit;
DBusActivatable=true
SingleMainWindow=true
X-GNOME-UsesNotifications=true
X-GNOME-SingleWindow=true

[Desktop Action quit]
Exec=/usr/bin/tga -quit
Name=Quit Telegram Access
Icon=application-exit
DESKTOP

cat > "$STAGE/usr/share/dbus-1/services/io.github.r1bqe.tga.service" <<'SERVICE'
[D-BUS Service]
Name=io.github.r1bqe.tga
Exec=/usr/bin/tga
SERVICE

cat > "$STAGE/usr/share/metainfo/io.github.r1bqe.tga.metainfo.xml" <<'METAINFO'
<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop">
  <id>io.github.r1bqe.tga</id>
  <metadata_license>CC0-1.0</metadata_license>
  <project_license>GPL-3.0-only</project_license>
  <name>Telegram Access</name>
  <summary>Accessible Telegram desktop client</summary>
  <description>
    <p>Telegram Access is an accessibility-focused desktop client based on Telegram Desktop.</p>
  </description>
  <developer id="io.github.r1bqe">
    <name>R1BQE</name>
  </developer>
  <url type="homepage">https://github.com/R1BQE/TGA</url>
  <url type="bugtracker">https://github.com/R1BQE/TGA/issues</url>
  <url type="vcs-browser">https://github.com/R1BQE/TGA/tree/dev</url>
  <launchable type="desktop-id">io.github.r1bqe.tga.desktop</launchable>
  <provides>
    <binary>Telegram</binary>
    <dbus type="session">io.github.r1bqe.tga</dbus>
    <mediatype>x-scheme-handler/tg</mediatype>
    <mediatype>x-scheme-handler/tonsite</mediatype>
    <mediatype>x-scheme-handler/ton</mediatype>
  </provides>
  <categories>
    <category>Network</category>
    <category>InstantMessaging</category>
  </categories>
</component>
METAINFO

for size in 16 32 48 64 128 256 512; do
  install -D -m 0644 \
    "$ROOT/Telegram/Resources/art/icon${size}.png" \
    "$STAGE/usr/share/icons/hicolor/${size}x${size}/apps/io.github.r1bqe.tga.png"
done

install -m 0644 "$ROOT/Telegram/Resources/icons/tray_monochrome.svg" \
  "$STAGE/usr/share/icons/hicolor/symbolic/apps/io.github.r1bqe.tga-symbolic.svg"
install -m 0644 "$ROOT/Telegram/Resources/icons/tray_monochrome_attention.svg" \
  "$STAGE/usr/share/icons/hicolor/symbolic/apps/io.github.r1bqe.tga-attention-symbolic.svg"
install -m 0644 "$ROOT/Telegram/Resources/icons/tray_monochrome_mute.svg" \
  "$STAGE/usr/share/icons/hicolor/symbolic/apps/io.github.r1bqe.tga-mute-symbolic.svg"

cat > "$STAGE/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
exit 0
POSTINST
chmod 0755 "$STAGE/DEBIAN/postinst"

cat > "$STAGE/DEBIAN/postrm" <<'POSTRM'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
exit 0
POSTRM
chmod 0755 "$STAGE/DEBIAN/postrm"

version="$(awk '$1 == "AppVersionStrSmall" { print $2; exit }' "$ROOT/Telegram/build/version")"
commit="${GITHUB_SHA:-$(git -C "$ROOT" rev-parse HEAD)}"
commit="${commit:0:7}"
if [[ -z "$version" ]]; then
  echo "Could not read AppVersionStrSmall from Telegram/build/version" >&2
  exit 1
fi
package_version="${version}+git${commit}"

cat > "$WORK_DIR/debian/control" <<CONTROL
Source: tga
Section: net
Priority: optional
Maintainer: R1BQE <noreply@github.com>
Standards-Version: 4.7.0

Package: tga
Architecture: amd64
Description: Accessible Telegram desktop client
 Telegram Access is an accessibility-focused desktop client based on Telegram Desktop.
CONTROL

cd "$WORK_DIR"
depends_output="$(dpkg-shlibdeps -O \
  -e "$STAGE/opt/tga/Telegram" \
  -e "$STAGE/opt/tga/TelegramHelpers/TelegramWidgetHelper")"
depends="$(printf '%s\n' "$depends_output" | sed -n 's/^shlibs:Depends=//p' | tail -n 1)"
if [[ -z "$depends" ]]; then
  echo "dpkg-shlibdeps did not produce runtime dependencies." >&2
  printf '%s\n' "$depends_output" >&2
  exit 1
fi

cat > "$STAGE/DEBIAN/control" <<CONTROL
Package: tga
Version: $package_version
Section: net
Priority: optional
Architecture: amd64
Maintainer: R1BQE <noreply@github.com>
Depends: $depends
Description: Accessible Telegram desktop client
 Telegram Access is an accessibility-focused desktop client based on Telegram Desktop.
CONTROL

mkdir -p "$DIST_DIR"
deb="$DIST_DIR/tga_${package_version}_amd64.deb"
dpkg-deb --build --root-owner-group "$STAGE" "$deb"
dpkg-deb --info "$deb"
sha256sum "$deb" > "$deb.sha256"
echo "Created package: $deb"
