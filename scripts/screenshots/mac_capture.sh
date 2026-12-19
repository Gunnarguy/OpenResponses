#!/bin/zsh
# Captures the Mac listing scenes (APP_DESKTOP, 2880x1800) from the Debug macOS build.
# Ported from OpenIntelligence's scripts/screenshots/mac_capture.sh on 2026-12-19. NOT RUN YET: see "What remains".
#
# Usage, from the Claude desktop app's Terminal panel (not the agent's Bash tool, see below):
#   zsh scripts/screenshots/mac_capture.sh <raw_out_dir>
# then: python3 scripts/screenshots/compose_store_screenshots.py <raw_out_dir> <composed_dir>
#
# Build first, through the shared build lock:
#   ~/.agents/bin/buildlock -- xcodebuild build -project OpenResponses.xcodeproj -scheme OpenResponses \
#     -destination platform=macOS -derivedDataPath /private/tmp/openresponses-derived-mac
#
# Why it runs this way (OpenIntelligence, 2026-09-23):
# - Screen recording is granted to Claude.app. The agent's Bash tool runs under the disclaimed claude-code helper,
#   where `screencapture` says "could not create image from display". The Terminal panel runs under Claude.app.
# - The window is placed at 1440x900 points on the built-in 2x display, so a window capture is 2880x1800. System
#   Events does the placing; macOS asks once to let Claude control it. POS assumes the built-in display sits left of
#   the main one: read `NSScreen.screens` and change POS if the arrangement differs.
# - `open -g` keeps the app in the background; it sometimes opens no window, so File > New Chat... is not a window
#   command here: if no window appears the scene is reported and skipped.
# - `screencapture -l` captures one window. An alert or a sheet is its own window, so every on-screen window of the
#   app is captured: mac-<scene>.w1.png (largest, the chat window), .w2.png, ... and mac-<scene>.windows.txt
#   ("id x y w h" per window), which compose_store_screenshots.py layers. A scene with one window is saved as
#   mac-<scene>.png.
#
# Scenes are the plan's Mac set: model-lock, web-search, request-inspector, model-picker, workbench. The app stages
# each with --screenshot --screenshot-scene <id> (OpenResponses/App/ScreenshotMode.swift): no network, no API key,
# nothing saved (settings are overridden in the argument domain, the chat lives in a temporary folder).
#
# What remains (nobody could answer a macOS prompt on 2026-12-19):
# 1. Run it once from the Terminal panel and approve the System Events prompt.
# 2. workbench opens the Mac's Settings window (its own window) on API Workbench. It is captured as a second window
#    over the chat window; if the listing should show the Settings window alone, compose from mac-workbench.w2.png.
# 3. model-lock is an alert and request-inspector and model-picker are sheets: check that they present while the app
#    is in the background (OpenIntelligence's sheets did not); if not, drop `-g` from `open` for those scenes.
# 4. Measure the callout boxes on the captures and add them to MAC_SCENES in compose_store_screenshots.py.
set -u
OUT=${1:?usage: mac_capture.sh <raw_out_dir>}
mkdir -p "$OUT"
HERE=${0:A:h}
APP=${APP:-/private/tmp/openresponses-derived-mac/Build/Products/Debug/OpenResponses.app}
BIN="$APP/Contents/MacOS/OpenResponses"
POS=${POS:-"-1600, 424"}   # top-left of the window in global points, on the built-in display
[[ -x $HERE/.winid ]] || swiftc -O -o "$HERE/.winid" "$HERE/winid.swift"
[[ -x $HERE/.winlist ]] || swiftc -O -o "$HERE/.winlist" "$HERE/winlist.swift"
se() { osascript -e "tell application \"System Events\" to tell (first process whose unix id is $1) to $2" >/dev/null 2>&1; }
shoot() { # name seconds args...
  local name=$1 wait=$2; shift 2
  pkill -f "$BIN"; sleep 2
  open ${=OPENFLAGS--g} -n "$APP" --args -ApplePersistenceIgnoreState YES "$@"
  sleep 5
  local pid=$(pgrep -f "$BIN" | head -1) i
  for i in 1 2 3 4 5 6; do [[ -n $("$HERE/.winid" $pid) ]] && break; sleep 2; done
  local main=$("$HERE/.winid" $pid | cut -d' ' -f1)
  [[ -z $main ]] && { echo "$name: no window"; return; }
  se $pid "set position of (first window whose title is not \"Settings\") to {$POS}"
  se $pid 'set size of (first window whose title is not "Settings") to {1440, 900}'
  sleep $wait
  local rows=("${(@f)$("$HERE/.winlist" $pid)}")
  if (( ${#rows} <= 1 )); then
    screencapture -x -o -l "$main" "$OUT/mac-$name.png" && echo "$name: $(sips -g pixelWidth -g pixelHeight "$OUT/mac-$name.png" | awk '/pixel/ {printf $2" "}')"
  else
    print -l $rows > "$OUT/mac-$name.windows.txt"
    local n=0 row
    for row in $rows; do
      n=$((n + 1))
      screencapture -x -o -l "${row%% *}" "$OUT/mac-$name.w$n.png"
    done
    echo "$name: $n windows"
  fi
}
# "--screenshot YES": AppKit reads arguments as "-key value" pairs, and with a bare --screenshot the scene id was left
# over and taken as a file to open, so the app opened no window (measured 2026-12-19).
shoot model-lock 8 --screenshot YES --screenshot-scene model-lock
shoot web-search 8 --screenshot YES --screenshot-scene web-search
shoot request-inspector 8 --screenshot YES --screenshot-scene request-inspector
shoot model-picker 8 --screenshot YES --screenshot-scene model-picker
shoot workbench 8 --screenshot YES --screenshot-scene workbench
pkill -f "$BIN"
echo MAC_CAPTURE_DONE
