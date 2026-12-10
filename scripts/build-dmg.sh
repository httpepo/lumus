#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
VERSION="$(plutil -extract CFBundleShortVersionString raw "$ROOT/Bundle/Info.plist")"
DMG="$ROOT/build/Lumus-$VERSION.dmg"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

"$ROOT/scripts/build-app.sh"

ditto "$ROOT/build/Lumus.app" "$STAGING/Lumus.app"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname Lumus -srcfolder "$STAGING" -format UDZO -ov "$DMG"
hdiutil verify "$DMG"
echo "built $DMG"
