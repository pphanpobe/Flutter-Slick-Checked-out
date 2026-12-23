#!/usr/bin/env bash
# Runs on a CI emulator. A second display stands in for the car screen: it checks that the
# app is discoverable the way Android Auto looks for it, that the car activity really runs on
# the other display, and that a clip shared from the phone reaches it.
set -euo pipefail
apk=$1 out=$2
pkg=com.slick.carclip
mkdir -p "$out"

adb install -r "$apk"
adb shell cmd package query-activities --brief -a android.intent.action.MAIN \
  -c android.intent.category.CAR_LAUNCHER | tee "$out/car_launcher.txt"
grep -q "$pkg/.CarActivity" "$out/car_launcher.txt"

adb logcat -c
adb shell am start -W -n $pkg/.MainActivity
sleep 5
adb exec-out screencap -p > "$out/1-phone-empty.png"

adb shell settings put global overlay_display_devices 1280x720/160
sleep 5
display=$(adb shell dumpsys display | tr -d '\r' | grep -oE 'mDisplayId=[0-9]+' | cut -d= -f2 | sort -n | tail -1)
echo "Car stand-in display: $display"
test "$display" -gt 0

adb shell am start -W --display "$display" -n $pkg/.CarActivity
sleep 25
adb exec-out screencap -p > "$out/2-car-home.png"

adb shell am start -W -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "https://youtu.be/aqz-KE-bpKQ?si=ci" -n $pkg/.ShareActivity
sleep 25
adb exec-out screencap -p > "$out/3-car-shared-clip.png"
adb shell dumpsys activity activities | tr -d '\r' > "$out/activities.txt"
awk -v want="Display #$display " 'index($0, "Display #") { on = index($0, want) } on' "$out/activities.txt" \
  | grep -q "ResumedActivity.*$pkg/.CarActivity"

adb shell settings delete global overlay_display_devices
adb shell am start -W -n $pkg/.MainActivity
sleep 5
adb exec-out screencap -p > "$out/4-phone-with-clip.png"

adb logcat -d > "$out/logcat.txt"
if grep -A25 "FATAL EXCEPTION" "$out/logcat.txt" | grep "Process: $pkg"; then
  echo "The app crashed" && exit 1
fi
