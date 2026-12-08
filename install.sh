#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h}"
APP="$HOME/Applications/OCQuota.app"
CONTENTS="$APP/Contents"

echo "Building OCQuota..."
swift build --package-path "$ROOT" -c release

if pgrep -x OCQuota >/dev/null 2>&1; then
  echo "Stopping existing OCQuota..."
  pkill -x OCQuota || true
  sleep 0.5
fi

mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$ROOT/.build/release/OCQuota" "$CONTENTS/MacOS/OCQuota"
chmod +x "$CONTENTS/MacOS/OCQuota"

if [[ ! -f "$ROOT/Resources/AppIcon.icns" && -f "$ROOT/scripts/generate_icon.swift" ]]; then
  echo "Generating AppIcon.icns..."
  swift "$ROOT/scripts/generate_icon.swift" "$ROOT/Resources/AppIcon.icns"
fi
if [[ -f "$ROOT/Resources/AppIcon.icns" ]]; then
  cp "$ROOT/Resources/AppIcon.icns" "$CONTENTS/Resources/AppIcon.icns"
fi

cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>OCQuota</string>
  <key>CFBundleDisplayName</key>
  <string>OCQuota</string>
  <key>CFBundleIdentifier</key>
  <string>local.dev.OCQuota</string>
  <key>CFBundleExecutable</key>
  <string>OCQuota</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleVersion</key>
  <string>26</string>
  <key>CFBundleShortVersionString</key>
  <string>3.3.0</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
</dict>
</plist>
PLIST

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
fi

echo "Installed to $APP"
open "$APP"

cat <<'NOTE'

Menu bar shows remaining context tokens and percentage for the active or most recent OpenCode session.
Click it to view token breakdown, quota & reset countdowns, today's usage, and Refresh / Open Console / Quit.
To start at login: System Settings > General > Login Items & Extensions > Open at Login.
Uninstall: rm -rf "$HOME/Applications/OCQuota.app"
NOTE
