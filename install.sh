#!/bin/zsh
# Builds a Release copy of CLEARView and installs it in /Applications.
# Run again after making changes to update the installed app.
set -euo pipefail

# Building as root would leave build/ owned by root; the script asks for sudo itself only when it's needed.
if [[ $EUID -eq 0 ]]; then
  echo "Run ./install.sh without sudo; it asks for your password only if it needs it to update /Applications." >&2
  exit 1
fi

cd "$(dirname "$0")"
APP_NAME="CLEARView.app"
DESTINATION="/Applications/$APP_NAME"

echo "Building Release…"
xcodebuild -project CLEARView.xcodeproj -scheme CLEARView -configuration Release \
  -derivedDataPath build -quiet build

if pgrep -xq CLEARView; then
  echo "Quitting the running app…"
  osascript -e 'quit app id "com.example.CLEARView"' || true
  sleep 1
fi

# Only the copy into /Applications uses sudo, and only when this account can't replace the app itself.
SUDO=()
if [[ ! -w /Applications || ( -e "$DESTINATION" && ! -O "$DESTINATION" ) ]]; then
  echo "Administrator access is needed to update $DESTINATION."
  SUDO=(sudo)
fi

echo "Installing to $DESTINATION…"
$SUDO rm -rf "$DESTINATION"
$SUDO ditto "build/Build/Products/Release/$APP_NAME" "$DESTINATION"
# ditto keeps the build's dates, and Xcode leaves the bundle's own date alone when only a resource such as the icon
# changes. The Dock keeps showing its cached icon for an app whose date hasn't changed, so give the new copy a new one.
$SUDO touch "$DESTINATION"

# Make Finder and Launch Services pick up the new copy and its icon, and forget the build copy, so Open With and
# `open -a CLEARView` don't launch it instead.
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -u "build/Build/Products/Release/$APP_NAME" 2>/dev/null || true
"$LSREGISTER" -f "$DESTINATION"

echo "Done. Open CLEARView from Applications, Launchpad or Spotlight."
