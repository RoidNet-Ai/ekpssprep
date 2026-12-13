#!/usr/bin/env bash
# App Review screen recording (Guideline 2.1): cold launch -> onboarding ->
# home/subjects with free counts -> free question + explanation -> mock exam
# (Pro locked) -> paywall -> settings. Human-like pacing: varied pauses and
# slow swipes. Airplane mode like the proven device smoke (billing/ads
# unreachable must keep free open and paid locked; paywall still explains
# Pro). Fixed coordinates for the Pixel 5 profile (1080x2340); Flutter
# exposes no uiautomator text here and dumps hang, so no dump-based taps.
#
# Recording is HOST-side via the emulator console (`adb emu record`), not
# guest `screenrecord`: two earlier runs with screenrecord on the
# swiftshader emulator produced empty screencaps after onboarding, no mp4,
# and a hung adb (45-min job timeout). The same emulator without
# screenrecord passes the device smoke. Every adb call is timeout-wrapped
# so a wedged adb can never hang the job again.
set +e
mkdir -p review-recording
PKG=com.roidnet.ekpssprep
RAW="$PWD/review-recording/raw.webm"
LOG=review-recording/record.log
: > "$LOG"

a() { timeout 25 adb "$@"; }

a wait-for-device
a shell settings put global window_animation_scale 1
a shell settings put global transition_animation_scale 1
a shell settings put global animator_duration_scale 1
a shell cmd connectivity airplane-mode enable || a shell settings put global airplane_mode_on 1
sleep 3

a uninstall $PKG || true
timeout 180 adb install build/app/outputs/apk/debug/app-debug.apk || exit 1
a logcat -c

shot() {
  timeout 20 adb exec-out screencap -p > "review-recording/$1.png"
  if [ ! -s "review-recording/$1.png" ]; then
    sleep 2
    timeout 20 adb exec-out screencap -p > "review-recording/$1.png"
  fi
  ls -l "review-recording/$1.png"
}
alive() { a shell pidof $PKG >/dev/null && echo "alive: $1" || echo "DEAD: $1"; }
tap() { a shell input tap "$1" "$2"; }
swipe_up() { a shell input swipe 540 1750 540 950 650; }
swipe_down() { a shell input swipe 540 950 540 1750 650; }

echo "=== start host-side recording, cold launch ===" | tee -a "$LOG"
timeout 20 adb emu record start --time-limit 300 "$RAW" >>"$LOG" 2>&1
echo "record start rc=$?" >>"$LOG"
sleep 1.5
a shell am start -n $PKG/.MainActivity
sleep 15
shot 01-onboarding; alive onboarding

echo "=== onboarding Next, Next, Start ==="
sleep 2.6
tap 540 2100
sleep 3.4
shot 02-onboarding-2
sleep 1.8
tap 540 2100
sleep 3.1
shot 03-onboarding-3
sleep 2.2
tap 540 2100
sleep 8
shot 04-home; alive home

echo "=== browse subjects (free counts) ==="
swipe_up; sleep 3.0
shot 05-subjects-scroll
swipe_down; sleep 2.6
shot 06-home-again

echo "=== open Turkish subject, first free question ==="
tap 540 1280
sleep 4.5
shot 07-question-list; alive list
swipe_up; sleep 2.8
shot 08-list-scroll
swipe_down; sleep 2.4
tap 540 620
sleep 4.5
shot 09-question; alive question

echo "=== answer and read explanation ==="
sleep 3.0
tap 340 1180
sleep 5
shot 10-explanation
swipe_up; sleep 3.4
shot 11-explanation-scroll
a shell input keyevent 4
sleep 2.8
a shell input keyevent 4
sleep 3.2
shot 12-back-home; alive back-home

echo "=== mock exam (Pro locked) then paywall ==="
tap 324 2120
sleep 4.5
shot 13-mock-locked; alive mock
sleep 1.6
tap 540 1450
sleep 6.5
shot 14-paywall; alive paywall
swipe_up; sleep 3.6
shot 15-paywall-scroll
swipe_up; sleep 3.2
shot 16-paywall-scroll-2

echo "=== close paywall, settings ==="
a shell input keyevent 4
sleep 3.0
tap 972 2120
sleep 4.5
shot 17-settings; alive settings
swipe_up; sleep 3.2
shot 18-settings-scroll
sleep 2.5

echo "=== stop recording ===" | tee -a "$LOG"
timeout 20 adb emu record stop >>"$LOG" 2>&1
echo "record stop rc=$?" >>"$LOG"
sleep 3
ls -l review-recording/ | tee -a "$LOG"
timeout 30 adb logcat -d -v time > review-recording/logcat.txt
grep -A5 "FATAL EXCEPTION" review-recording/logcat.txt | head -30
alive end
if [ -s "$RAW" ]; then
  echo "RECORDING_OK $(stat -c%s "$RAW") bytes"
  exit 0
fi
echo "::error::host-side recording produced no file"
exit 1
