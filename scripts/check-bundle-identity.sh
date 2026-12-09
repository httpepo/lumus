#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
APP="${1:-$ROOT/build/Lumus.app}"
APP_ID="$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")"
failures=0

plist_value() {
  plutil -extract "$2" raw "$1" 2>/dev/null || echo none
}

for job in "$APP"/Contents/Library/LaunchAgents/*.plist; do
  label="$(plist_value "$job" Label)"
  program="$(plist_value "$job" BundleProgram)"
  owner="$APP/$program"
  owner="${owner%/Contents/MacOS/*}"
  owner_id="$(plist_value "$owner/Contents/Info.plist" CFBundleIdentifier)"
  background="$(plist_value "$owner/Contents/Info.plist" LSUIElement)"
  if [[ ! -x "$APP/$program" ]]; then
    print -u2 "FAIL $label: $program is not an executable in $APP"
    failures=$((failures + 1))
  elif [[ "$owner_id" == "$APP_ID" ]]; then
    print -u2 "FAIL $label: $program belongs to the bundle $owner_id, so LaunchServices runs it as the app"
    failures=$((failures + 1))
  elif [[ "$background" != "true" ]]; then
    print -u2 "FAIL $label: bundle $owner_id lacks LSUIElement true"
    failures=$((failures + 1))
  else
    print "ok $label: $program runs as $owner_id"
  fi
done

exit $((failures > 0))
