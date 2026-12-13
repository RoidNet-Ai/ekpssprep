#!/usr/bin/env bash
# App Review screen recording (Guideline 2.1): cold launch -> onboarding ->
# home/subjects with free counts -> free question + explanation -> mock exam
# (Pro locked) -> paywall -> settings. Human-like pacing: varied pauses and
# slow swipes. Runs inside the emulator step of review_recording.yml.
set +e
mkdir -p review-recording
PKG=com.roidnet.ekpssprep

adb wait-for-device
# Natural animation speeds for a human-like recording.
adb shell settings put global window_animation_scale 1
adb shell settings put global transition_animation_scale 1
adb shell settings put global animator_duration_scale 1

adb uninstall $PKG || true
adb install build/app/outputs/apk/debug/app-debug.apk || exit 1

shot() { adb exec-out screencap -p > "review-recording/$1.png"; }
# Tap the centre of the first UI node whose text/content-desc contains $1;
# fall back to fixed coordinates $2 $3 when semantics are not exposed.
tap_text() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml review-recording/ui-last.xml >/dev/null 2>&1
  XY=$(python3 - "$1" <<'PY'
import re, sys
needle = sys.argv[1].lower()
try:
    xml = open('review-recording/ui-last.xml', encoding='utf-8').read()
except Exception:
    sys.exit(0)
for m in re.finditer(r'(?:text|content-desc)="([^"]*)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', xml):
    label = m.group(1).lower()
    if needle in label:
        x1, y1, x2, y2 = map(int, m.groups()[1:])
        if x2 - x1 > 20 and y2 - y1 > 20:
            print((x1 + x2) // 2, (y1 + y2) // 2)
            break
PY
)
  if [ -n "$XY" ]; then
    echo "tap_text '$1' -> $XY"
    adb shell input tap $XY
  else
    echo "tap_text '$1' not found, fallback $2 $3"
    adb shell input tap "$2" "$3"
  fi
}
swipe_up() { adb shell input swipe 540 1750 540 950 650; }
swipe_down() { adb shell input swipe 540 950 540 1750 650; }

echo "=== start recording, cold launch ==="
adb shell screenrecord --size 720x1560 --bit-rate 6000000 --time-limit 170 /sdcard/review.mp4 &
REC_PID=$!
sleep 2
adb shell am start -n $PKG/.MainActivity
sleep 9
shot 01-onboarding

echo "=== onboarding Next, Next, Start ==="
sleep 2.4
tap_text "Next" 540 2100
sleep 3.2
shot 02-onboarding-2
tap_text "Next" 540 2100
sleep 2.8
shot 03-onboarding-3
tap_text "Start" 540 2100
sleep 5.5
shot 04-home

# A welcome/paywall sheet may appear after onboarding; close it if present.
tap_text "Not now" 540 1900
sleep 1.5
adb shell input keyevent 4
sleep 2

echo "=== browse subjects (free counts) ==="
swipe_up; sleep 2.6
shot 05-subjects-scroll
swipe_down; sleep 2.2

echo "=== open Turkish subject, first free question ==="
tap_text "Turkish" 540 1250
sleep 4
shot 06-question-list
swipe_up; sleep 2.4
swipe_down; sleep 2
tap_text "1" 540 700
sleep 4
shot 07-question

echo "=== answer and read explanation ==="
sleep 2.6
tap_text "A" 300 1150
sleep 4.5
shot 08-explanation
swipe_up; sleep 3
shot 09-explanation-scroll
adb shell input keyevent 4
sleep 2.5
adb shell input keyevent 4
sleep 3
shot 10-back-home

echo "=== mock exam (Pro locked) then paywall ==="
adb shell input tap 324 2120
sleep 4
shot 11-mock-locked
tap_text "See Pro plans" 540 1400
sleep 6
shot 12-paywall
swipe_up; sleep 3.4
shot 13-paywall-scroll
swipe_up; sleep 3
shot 14-paywall-scroll-2

echo "=== close paywall, settings ==="
adb shell input keyevent 4
sleep 2.6
tap_text "Not now" 540 1900
sleep 1.6
adb shell input tap 972 2120
sleep 4
shot 15-settings
swipe_up; sleep 3
shot 16-settings-scroll
sleep 2

echo "=== stop recording ==="
adb shell pkill -INT screenrecord
sleep 4
kill $REC_PID 2>/dev/null
adb pull /sdcard/review.mp4 review-recording/ekpssprep-review-recording.mp4
ls -l review-recording/
adb shell pidof $PKG || echo "app not running at end"
