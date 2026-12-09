#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
APP="$ROOT/build/Lumus.app"
CONTENTS="$APP/Contents"
typeset -A HELPERS=(LumusAgent local.lumus.agent lumusctl local.lumus.ctl)

swift build -c release --package-path "$ROOT"
BIN="$(swift build -c release --package-path "$ROOT" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Library/LaunchAgents"
cp "$ROOT/Bundle/Info.plist" "$CONTENTS/Info.plist"
cp "$ROOT/Bundle/local.lumus.agent.plist" "$CONTENTS/Library/LaunchAgents/"
cp "$BIN/Lumus" "$CONTENTS/MacOS/"
for helper identifier in ${(kv)HELPERS}; do
  cp "$BIN/$helper" "$CONTENTS/MacOS/"
  codesign --force --sign - --identifier "$identifier" "$CONTENTS/MacOS/$helper"
done
codesign --force --sign - "$APP"
codesign --verify --strict --verbose=2 "$APP"
echo "built $APP"
