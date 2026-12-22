#!/bin/bash
set -euo pipefail
mkdir -p results
test -f dist/BubbleIsland-iPad.ipa
work="$(mktemp -d)"
unzip -q dist/BubbleIsland-iPad.ipa -d "$work"
app="$work/Payload/BubbleIsland.app"
sdk="$(xcrun --sdk iphonesimulator --show-sdk-path)"
device="$(xcrun simctl list -j devices available | python3 -c '
import sys,json
d=[(v,i) for v,l in json.load(sys.stdin)["devices"].items() if ".iOS-" in v for i in l if "iPad" in i["name"]]
d.sort(key=lambda t:(t[0],"11-inch" in t[1]["name"],"Air" in t[1]["name"]),reverse=True)
print(d[0][0],d[0][1]["name"],file=sys.stderr)
print(d[0][1]["udid"])')"
xcrun simctl boot "$device"
xcrun --sdk iphonesimulator swiftc -parse-as-library -swift-version 5 -target "$(uname -m)-apple-ios16.4-simulator" -sdk "$sdk" -module-name BubbleIsland -framework UIKit -framework WebKit -O native/Game.swift native/Probe.swift -o "$app/BubbleIsland"
plutil -replace CFBundleSupportedPlatforms.0 -string iPhoneSimulator "$app/Info.plist"
codesign --force --sign - --timestamp=none "$app"
xcrun simctl bootstatus "$device"
id=games.bubbleisland.solo
xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" "$id"
data="$(xcrun simctl get_app_container "$device" "$id" data)"
for i in $(seq 1 45); do
  if [ -s "$data/Documents/launch.json" ]; then break; fi
  sleep 1
done
xcrun simctl io "$device" screenshot results/launch.png
for i in $(seq 1 35); do
  if [ -s "$data/Documents/played.json" ]; then break; fi
  sleep 1
done
xcrun simctl io "$device" screenshot results/played.png
cp "$data"/Documents/*.json results/ || true
cat results/*.json || true
python3 - <<'PY'
import json
def get(f):
    return json.load(open("results/"+f+".json"))
g=get("launch")
assert g["webgl"] and g["avatar"] and g["level"]=="椰风海滩",g
assert g["controls"] and g["touch"]>0,g
play=get("played")
assert play["clock"]!="00:00" and play["paused"],play
PY
