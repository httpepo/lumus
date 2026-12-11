#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
CATALOG="${1:-$ROOT/Bundle/Localizable.xcstrings}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
STRINGS="$WORK/strings"
mkdir -p "$STRINGS"

for product in Lumus LumusMenu; do
  swift build --package-path "$ROOT" --build-path "$WORK/build" --product "$product" \
    -Xswiftc -emit-localized-strings -Xswiftc -emit-localized-strings-path -Xswiftc "$STRINGS"
done
xcrun xcstringstool sync "$CATALOG" --stringsdata "$STRINGS"/*.stringsdata
