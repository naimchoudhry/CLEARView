#!/bin/zsh
# Builds a Release copy of CLEARView and installs it in /Applications, or in ~/Applications for an account that
# isn't an administrator's. Run again after making changes to update the installed app.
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

# Only the move into /Applications uses sudo, and only when this account can't replace the app itself. An account
# that isn't an administrator's can't use sudo, so it gets its own copy in ~/Applications instead, which macOS lists
# in Launchpad and Spotlight too.
SUDO=()
if [[ ! -w /Applications || ( -e "$DESTINATION" && ! -O "$DESTINATION" ) ]]; then
  if [[ " $(id -Gn) " == *" admin "* ]]; then
    echo "Administrator access is needed to update $DESTINATION."
    SUDO=(sudo)
  else
    DESTINATION="$HOME/Applications/$APP_NAME"
    echo "This account isn't an administrator's, so the app goes in ~/Applications."
    mkdir -p "$HOME/Applications"
  fi
fi

BUILT="build/Build/Products/Release/$APP_NAME"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# The new copy is moved, not copied, so no second CLEARView is left in build/: Spotlight lists every app in the
# folders it indexes, and macOS can register a leftover copy again, for Open With and `open -a`, after it has been
# unregistered. Xcode registers the build copy as it builds, so unregister it while it's still there. The next build
# makes a new one. It's moved in beside the old copy first, under a name that isn't an app's, so a move that fails
# leaves the installed app as it was.
echo "Installing to $DESTINATION…"
STAGED="$DESTINATION.new"
"$LSREGISTER" -u "$BUILT" 2>/dev/null || true
$SUDO rm -rf "$STAGED"
$SUDO mv "$BUILT" "$STAGED"
$SUDO rm -rf "$DESTINATION"
$SUDO mv "$STAGED" "$DESTINATION"
# The build's dates come with it, and Xcode leaves the bundle's own date alone when only a resource such as the icon
# changes. The Dock keeps showing its cached icon for an app whose date hasn't changed, so give the new copy a new one.
$SUDO touch "$DESTINATION"

# Make Finder and Launch Services pick up the new copy and its icon.
"$LSREGISTER" -f "$DESTINATION"

echo "Done. Open CLEARView from ${DESTINATION:h}, Launchpad or Spotlight."
