#!/usr/bin/env bash
# Simulator .app'ini kurar, acar ve WAIT saniye sonra hala yasiyor mu bakar.
# Kullanim: ios_launch_smoke.sh <Runner.app> <iOS surumu> <cihaz adi>...
set -euo pipefail
APP=$1; OS=$2; shift 2
BUNDLE=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$APP/Info.plist")
WAIT=${WAIT:-30}
OUT=${OUT:-/tmp/ios-launch}
mkdir -p "$OUT"
failed=0
for NAME in "$@"; do
  UDID=$(xcrun simctl list devices available -j | OS="$OS" NAME="$NAME" python3 -c '
import json, os, sys
suffix = "iOS-" + os.environ["OS"].replace(".", "-")
for runtime, devices in json.load(sys.stdin)["devices"].items():
    if runtime.endswith(suffix):
        for device in devices:
            if device["name"] == os.environ["NAME"]:
                print(device["udid"]); sys.exit()
sys.exit("Simulator yok: " + os.environ["NAME"] + " / iOS " + os.environ["OS"])')
  xcrun simctl bootstatus "$UDID" -b
  xcrun simctl install "$UDID" "$APP"
  PID=$(xcrun simctl launch "$UDID" "$BUNDLE" | awk '{print $NF}')
  echo "$NAME: pid=$PID"
  sleep "$WAIT"
  xcrun simctl io "$UDID" screenshot "$OUT/${NAME// /_}.png" || true
  # Simulator surecleri host surecidir; pid olduyse uygulama coktu.
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
    echo "$NAME: ACIK"
  else
    echo "::error::$NAME: uygulama acilista coktu"
    failed=1
    xcrun simctl spawn "$UDID" log show --last 3m --style compact \
      --predicate 'process == "Runner"' | grep -i -E "scene|exception|fatal|assert|terminat" | tail -40 || true
  fi
  xcrun simctl shutdown "$UDID" || true
done
cp "$HOME"/Library/Logs/DiagnosticReports/Runner*.ips "$OUT"/ 2>/dev/null || true
exit $failed
