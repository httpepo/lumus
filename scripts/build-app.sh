#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
APP="$ROOT/build/Lumus.app"
CONTENTS="$APP/Contents"
AGENT="$CONTENTS/Library/LoginItems/LumusAgent.app"

swift build -c release --package-path "$ROOT"
BIN="$(swift build -c release --package-path "$ROOT" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Library/LaunchAgents" "$AGENT/Contents/MacOS"
cp "$ROOT/Bundle/Info.plist" "$CONTENTS/Info.plist"
cp "$ROOT/Bundle/local.lumus.agent.plist" "$CONTENTS/Library/LaunchAgents/"
cp "$ROOT/Bundle/LumusAgent-Info.plist" "$AGENT/Contents/Info.plist"
cp "$BIN/LumusAgent" "$AGENT/Contents/MacOS/"
cp "$BIN/Lumus" "$BIN/lumusctl" "$CONTENTS/MacOS/"
codesign --force --sign - "$AGENT"
codesign --force --sign - --identifier local.lumus.ctl "$CONTENTS/MacOS/lumusctl"
codesign --force --sign - "$APP"
codesign --verify --strict --deep --verbose=2 "$APP"
"$ROOT/scripts/check-bundle-identity.sh" "$APP"
echo "built $APP"
