#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
APP="$ROOT/build/Lumus.app"
CONTENTS="$APP/Contents"
AGENT="$CONTENTS/Library/LoginItems/LumusAgent.app"
MENU="$CONTENTS/Library/LoginItems/LumusMenu.app"
ASSET_INFO="$ROOT/build/AssetInfo.plist"
MINIMUM_SYSTEM_VERSION="$(plutil -extract LSMinimumSystemVersion raw "$ROOT/Bundle/Info.plist")"
IDENTITIES="$(security find-identity -v -p codesigning)"
IDENTITY="$(awk '/"Developer ID Application: / { print $2; exit }' <<< "$IDENTITIES")"
if [[ -z "$IDENTITY" ]]; then
  IDENTITY="$(awk '/"Apple Development: / { print $2; exit }' <<< "$IDENTITIES")"
fi

if [[ -z "$IDENTITY" ]]; then
  print -u2 "no Developer ID Application or Apple Development signing identity in the keychain: SMAppService pins an ad hoc agent to one cdhash"
  exit 1
fi

CATALOG="$ROOT/Bundle/Localizable.xcstrings"
SYNCED_CATALOG="$ROOT/build/strings/Localizable.xcstrings"
mkdir -p "${SYNCED_CATALOG:h}"
cp "$CATALOG" "$SYNCED_CATALOG"
"$ROOT/scripts/sync-strings.sh" "$SYNCED_CATALOG"
if ! cmp -s "$CATALOG" "$SYNCED_CATALOG"; then
  print -u2 "$CATALOG is out of sync with the code: run scripts/sync-strings.sh and translate the new entries"
  exit 1
fi

swift build -c release --package-path "$ROOT"
BIN="$(swift build -c release --package-path "$ROOT" --show-bin-path)"

rm -rf "$APP" "$ASSET_INFO"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources" "$CONTENTS/Library/LaunchAgents" "$AGENT/Contents/MacOS" \
  "$MENU/Contents/MacOS"
cp "$ROOT/Bundle/Info.plist" "$CONTENTS/Info.plist"
xcrun actool "$ROOT/Bundle/AppIcon.icon" "$ROOT/Bundle/Assets.xcassets" --compile "$CONTENTS/Resources" \
  --platform macosx --target-device mac --minimum-deployment-target "$MINIMUM_SYSTEM_VERSION" \
  --app-icon AppIcon --accent-color AccentColor --output-partial-info-plist "$ASSET_INFO" \
  --output-format human-readable-text --errors --warnings
for key in CFBundleIconName NSAccentColorName; do
  if ! plutil -extract "$key" raw "$ASSET_INFO" >/dev/null 2>&1; then
    print -u2 "actool did not compile $key from $ROOT/Bundle"
    exit 1
  fi
done
/usr/libexec/PlistBuddy -c "Merge $ASSET_INFO" "$CONTENTS/Info.plist"
xcrun xcstringstool compile "$CATALOG" --output-directory "$CONTENTS/Resources"
xcrun xcstringstool compile "$CATALOG" --output-directory "$MENU/Contents/Resources"
cp "$ROOT/Bundle/local.lumus.agent.plist" "$CONTENTS/Library/LaunchAgents/"
cp "$ROOT/Bundle/LumusAgent-Info.plist" "$AGENT/Contents/Info.plist"
cp "$BIN/LumusAgent" "$AGENT/Contents/MacOS/"
cp "$ROOT/Bundle/LumusMenu-Info.plist" "$MENU/Contents/Info.plist"
cp "$BIN/LumusMenu" "$MENU/Contents/MacOS/"
cp "$BIN/Lumus" "$BIN/lumusctl" "$CONTENTS/MacOS/"
codesign --force --timestamp --options runtime --sign "$IDENTITY" "$AGENT"
codesign --force --timestamp --options runtime --sign "$IDENTITY" "$MENU"
codesign --force --timestamp --options runtime --sign "$IDENTITY" --identifier local.lumus.ctl "$CONTENTS/MacOS/lumusctl"
codesign --force --timestamp --options runtime --sign "$IDENTITY" "$APP"
codesign --verify --strict --deep --verbose=2 "$APP"
"$ROOT/scripts/check-bundle-identity.sh" "$APP"
echo "built $APP"
