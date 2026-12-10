#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
VERSION="$(plutil -extract CFBundleShortVersionString raw "$ROOT/Bundle/Info.plist")"
TAG="v$VERSION"
DMG="$ROOT/build/Lumus-$VERSION.dmg"
CHANGES="$(git -C "$ROOT" status --porcelain)"
HEAD_COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
TAG_COMMIT="$(git -C "$ROOT" rev-parse -q --verify "refs/tags/$TAG^{commit}" || true)"
IDENTITY="$(security find-identity -v -p codesigning | awk '/"Developer ID Application: / { print $2; exit }')"
NOTARY_PROFILE="${LUMUS_NOTARY_PROFILE:-}"

if [[ -n "$CHANGES" ]]; then
  print -u2 "commit or stash the changes in $ROOT before packaging $TAG"
  exit 1
fi
if [[ "$HEAD_COMMIT" != "$TAG_COMMIT" ]]; then
  print -u2 "check out the tag $TAG before packaging it"
  exit 1
fi
if [[ -z "$IDENTITY" ]]; then
  print -u2 "no Developer ID Application signing identity in the keychain: Gatekeeper blocks a release signed for development"
  exit 1
fi
if [[ -z "$NOTARY_PROFILE" ]]; then
  print -u2 "set LUMUS_NOTARY_PROFILE to a profile saved with xcrun notarytool store-credentials"
  exit 1
fi
for plist in "$ROOT"/Bundle/*Info.plist; do
  if [[ "$(plutil -extract CFBundleShortVersionString raw "$plist")" != "$VERSION" ]]; then
    print -u2 "${plist:t} is not at version $VERSION"
    exit 1
  fi
done

WORK="$(mktemp -d)"
STAGING="$WORK/staging"
MOUNT="$WORK/mount"
trap 'if [[ -d "$MOUNT" && "$(stat -f %d "$MOUNT")" != "$(stat -f %d "$WORK")" ]]; then diskutil eject "$MOUNT" >/dev/null || true; fi; rm -rf "$WORK"' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
mkdir "$STAGING" "$MOUNT"

"$ROOT/scripts/build-app.sh"

ditto "$ROOT/build/Lumus.app" "$STAGING/Lumus.app"
ln -s /Applications "$STAGING/Applications"
rm -f "$DMG"
diskutil image create from --format UDZO --volumeName Lumus "$STAGING" "$DMG"
hdiutil verify "$DMG"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"

diskutil image attach --readOnly --nobrowse --mountPoint "$MOUNT" "$DMG"
codesign --verify --strict --deep --verbose=2 "$MOUNT/Lumus.app"
if ! codesign --display --verbose=2 "$MOUNT/Lumus.app" 2>&1 | grep '^Timestamp=' >/dev/null; then
  print -u2 "the app in $DMG has no secure timestamp"
  exit 1
fi
spctl --assess --type execute --verbose=2 "$MOUNT/Lumus.app"
"$ROOT/scripts/check-bundle-identity.sh" "$MOUNT/Lumus.app"
diskutil eject "$MOUNT"
echo "built $DMG"
