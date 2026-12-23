#!/usr/bin/env bash
# Runs on a CI emulator. A second display stands in for the car screen: it checks that the
# app is discoverable the way Android Auto looks for it, that the car activity really runs on
# the other display, that a shared clip and the mirrored phone show up there, and that
# unplugging does not leave the car UI on the phone. The device tests it runs first cover
# touches on the mirror and stopping playback when the car screen is hidden.
set -euo pipefail
apk=$1 test_apk=$2 out=$3
pkg=com.slick.carclip
mkdir -p "$out"

report() {
  status=$?
  adb logcat -d > "$out/logcat.txt" || true
  if [ $status -ne 0 ]; then
    echo "=== Failed. Related system log:"
    grep -E "$pkg|AccessibilityManager|MediaProjection|AndroidRuntime" "$out/logcat.txt" | tail -200 || true
  fi
}
trap report EXIT

adb install -r "$apk"
adb install -r "$test_apk"
adb shell cmd package query-activities --brief -a android.intent.action.MAIN \
  -c android.intent.category.CAR_LAUNCHER | tee "$out/car_launcher.txt"
grep -q "$pkg/.CarActivity" "$out/car_launcher.txt"

adb logcat -c
adb shell am instrument -w $pkg.test/androidx.test.runner.AndroidJUnitRunner | tee "$out/device-tests.txt"
grep -q '^OK (' "$out/device-tests.txt"

adb shell am start -W -n $pkg/.MainActivity
sleep 5
adb exec-out screencap -p > "$out/1-phone-empty.png"

adb shell settings put global overlay_display_devices 1280x720/160
sleep 5
display=$(adb shell dumpsys display | tr -d '\r' | grep -oE 'mDisplayId=[0-9]+' | cut -d= -f2 | sort -n | tail -1)
echo "Car stand-in display: $display"
test "$display" -gt 0

adb shell am start -W --display "$display" -n $pkg/.CarActivity
sleep 5
adb exec-out screencap -p > "$out/2-car-start.png"

adb shell am start -W -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT "https://youtu.be/aqz-KE-bpKQ?si=ci" -n $pkg/.ShareActivity
sleep 25
adb exec-out screencap -p > "$out/3-car-shared-clip.png"
adb shell dumpsys activity activities | tr -d '\r' > "$out/activities.txt"
awk -v want="Display #$display " 'index($0, "Display #") { on = index($0, want) } on' "$out/activities.txt" \
  | grep "ResumedActivity.*$pkg/.CarActivity"

# The app op stands in for the user's tap on Android's consent dialog. Turning the touch
# service off first makes Android bind it again after the device tests ended the process.
adb shell appops set $pkg PROJECT_MEDIA allow
adb shell settings delete secure enabled_accessibility_services
adb shell settings put secure enabled_accessibility_services $pkg/$pkg.TouchService
adb shell settings put secure accessibility_enabled 1
adb shell am start -W -n $pkg/.MainActivity --ez start_mirror true
sleep 20
adb exec-out screencap -p > "$out/4-car-mirror.png"
adb shell dumpsys activity services $pkg | tr -d '\r' > "$out/services.txt"
grep "MirrorService" "$out/services.txt"

adb shell settings delete global overlay_display_devices
sleep 5
if adb shell dumpsys activity services $pkg | grep "ServiceRecord.*MirrorService"; then
  echo "Still capturing the phone screen after unplugging" && exit 1
fi
adb shell dumpsys activity activities | tr -d '\r' > "$out/activities-unplugged.txt"
if grep "ResumedActivity.*$pkg/.CarActivity" "$out/activities-unplugged.txt"; then
  echo "The car UI stayed open on the phone after unplugging" && exit 1
fi
adb shell am start -W -n $pkg/.MainActivity
sleep 5
adb exec-out screencap -p > "$out/5-phone-with-clip.png"

adb logcat -d > "$out/logcat.txt"
if grep -A25 "FATAL EXCEPTION" "$out/logcat.txt" | grep "Process: $pkg"; then
  echo "The app crashed" && exit 1
fi
