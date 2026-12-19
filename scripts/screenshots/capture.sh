#!/bin/bash
# Captures the App Store screenshot scenes from a Debug simulator build (docs/store-screenshots-plan.md).
#
# Usage:
#   bash scripts/screenshots/capture.sh <iphone|ipad> <simulator udid> <raw_out_dir> [scene ...]
# then:
#   python3 scripts/screenshots/compose_store_screenshots.py <raw_out_dir> <composed_dir>
#
# The simulator must be one made for this ("OpenResponses shots", "OpenResponses shots iPad"), never
# "OpenResponses demo": the script installs the app on it and overrides its status bar. The app is launched with
# --screenshot --screenshot-scene <id> (OpenResponses/App/ScreenshotMode.swift), which stages each scene from canned
# data with no network request and no API key. `xcrun simctl io <udid> screenshot` needs no permission.
#
# APP is the built Debug .app. Build it once, through the shared build lock:
#   ~/.agents/bin/buildlock -- xcodebuild build -project OpenResponses.xcodeproj -scheme OpenResponses \
#     -destination "id=<udid>" -derivedDataPath /private/tmp/openresponses-derived
set -u
KIND=${1:?usage: capture.sh <iphone|ipad> <udid> <raw_out_dir> [scene ...]}
UDID=${2:?simulator udid}
OUT=${3:?raw output folder}
shift 3
APP=${APP:-/private/tmp/openresponses-derived/Build/Products/Debug-iphonesimulator/OpenResponses.app}
BUNDLE=${BUNDLE:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")}
WAIT=${WAIT:-7}   # seconds from launch to capture: the scene is presented at 0.9 s and scrolled by 3.3 s

case "$KIND" in
  iphone) ALL="model-lock web-search request-inspector python model-picker connectors decisions workbench" ;;
  ipad)   ALL="model-lock web-search request-inspector python model-picker decisions workbench" ;;  # no connectors on iPad
  *) echo "first argument is iphone or ipad"; exit 2 ;;
esac
SCENES=${*:-$ALL}

# Points to scroll the scene's list before the capture, so the part the headline is about is on screen.
scroll_for() {
  case "$KIND:$1" in
    iphone:decisions) echo 520 ;;
    iphone:workbench) echo 700 ;;
    ipad:decisions)   echo 2000 ;;  # past the end: the list stops at its last row, the answers
    ipad:workbench)   echo 860 ;;
    *) echo "" ;;
  esac
}

name=$(xcrun simctl list devices | grep "$UDID" | sed 's/ (.*//; s/^ *//')
case "$name" in
  *demo*) echo "refusing to use \"$name\""; exit 2 ;;
  "") echo "no simulator $UDID"; exit 2 ;;
esac

mkdir -p "$OUT"
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4
xcrun simctl install "$UDID" "$APP"

for scene in $SCENES; do
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1
  sleep 1
  scroll=${SCROLL:-$(scroll_for "$scene")}
  args="--screenshot --screenshot-scene $scene"
  [ -n "$scroll" ] && args="$args --screenshot-scroll $scroll"
  # shellcheck disable=SC2086
  xcrun simctl launch "$UDID" "$BUNDLE" $args >/dev/null || { echo "$scene: launch failed"; continue; }
  sleep "$WAIT"
  xcrun simctl io "$UDID" screenshot "$OUT/$KIND-$scene.png" >/dev/null 2>&1 \
    && echo "$scene: $(sips -g pixelWidth -g pixelHeight "$OUT/$KIND-$scene.png" | awk '/pixel/ {printf $2" "}')"
done
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1
echo CAPTURE_DONE
