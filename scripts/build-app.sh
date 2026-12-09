#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
APP="$ROOT/build/Wallflow.app"
CONTENTS="$APP/Contents"
HELPERS=(WallflowAgent wallflowctl)

swift build -c release --package-path "$ROOT"
BIN="$(swift build -c release --package-path "$ROOT" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Library/LaunchAgents"
cp "$ROOT/Bundle/Info.plist" "$CONTENTS/Info.plist"
cp "$ROOT/Bundle/app.wallflow.agent.plist" "$CONTENTS/Library/LaunchAgents/"
cp "$BIN/Wallflow" "$CONTENTS/MacOS/"
for helper in $HELPERS; do
  cp "$BIN/$helper" "$CONTENTS/MacOS/"
  codesign --force --sign - --identifier "app.wallflow.$helper" "$CONTENTS/MacOS/$helper"
done
codesign --force --sign - "$APP"
codesign --verify --strict --verbose=2 "$APP"
echo "built $APP"
