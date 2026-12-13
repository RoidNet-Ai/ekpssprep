#!/usr/bin/env bash
# App Review screen recording (Guideline 2.1): cold launch -> onboarding ->
# home/subjects with free counts -> free question + explanation -> mock exam
# (Pro locked) -> paywall -> settings. Human-like pacing: varied pauses and
# slow swipes. Airplane mode like the proven device smoke (billing/ads
# unreachable must keep free open and paid locked; paywall still explains
# Pro). Fixed coordinates for the Pixel 5 profile (1080x2340); Flutter
# exposes no uiautomator text here and dumps hang, so no dump-based taps.
#
# Three earlier runs died the same way: the API 30 swiftshader emulator
# itself died ~10 s after tapping onboarding Start (home load), with or
# without guest screenrecord — screencaps empty, adb device offline, no
# video. The emulator console has no `record` command (KO: unknown
# command). This version runs an API 34 guest (gfxstream stability),
# guest screenrecord at reduced 720x1560/2.5 Mbps, half-speed animations,
# live logcat streamed to the host so crash evidence survives emulator
# death, timeout-wrapped adb calls, and a fast abort if the device dies.
set +e
mkdir -p review-recording
PKG=com.roidnet.ekpssprep
RAW="review-recording/ekpssprep-review-recording.mp4"
LOG=review-recording/record.log
: > "$LOG"

a() { timeout 25 adb "$@"; }

a wait-for-device
a shell settings put global window_animation_scale 0.5
a shell settings put global transition_animation_scale 0.5
a shell settings put global animator_duration_scale 0.5
a shell cmd connectivity airplane-mode enable || a shell settings put global airplane_mode_on 1
a shell settings put secure anr_show_background 0
sleep 20

a uninstall $PKG || true
timeout 180 adb install build/app/outputs/apk/profile/app-profile.apk || exit 1
# Pre-warm (unrecorded): first boot on API 34 google_apis throws a Pixel
# Launcher ANR dialog that modally blocks every onboarding tap (run
# 49121794685 video never left onboarding). Launch once, dismiss any ANR
# dialog via its Wait row (harmless centre tap when absent), then clear
# data so the recorded launch is a true first-run onboarding.
a shell am start -n $PKG/.MainActivity
sleep 20
a shell input tap 540 1350
sleep 3
a shell am force-stop $PKG
a shell pm clear $PKG
# The launcher ANR recurs during recording and blocks taps for most of
# the video (run 49126207577). Remove it from the picture: app becomes
# the home activity and Pixel Launcher is disabled for this user.
a shell cmd package set-home-activity $PKG/.MainActivity
a shell pm disable-user --user 0 com.google.android.apps.nexuslauncher
sleep 5
a shell input tap 540 1350
sleep 2
a shell input tap 540 1350
sleep 2
a logcat -c

# No screencaps while screenrecord runs: they hang/return empty on this
# emulator and stall the flow (run 49123466538). Stage QC is done from
# extracted video frames instead; one real screenshot after recording.
shot() { echo "stage: $1"; }
alive() { a shell pidof $PKG >/dev/null && echo "alive: $1" || echo "DEAD: $1"; }
tap() { a shell input tap "$1" "$2"; }
swipe_up() { a shell input swipe 540 1750 540 950 650; }
swipe_down() { a shell input swipe 540 950 540 1750 650; }

timeout 10 adb logcat -c
adb logcat -v time > review-recording/logcat-live.txt 2>&1 &
echo "=== start guest screenrecord (720x1560), cold launch ===" | tee -a "$LOG"
adb shell "screenrecord --size 720x1560 --bit-rate 2500000 --time-limit 170 /sdcard/review.mp4" >>"$LOG" 2>&1 &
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
if ! a shell pidof $PKG >/dev/null; then
  echo "::error::app died after onboarding Start; aborting early" | tee -a "$LOG"
  timeout 10 adb devices >>"$LOG" 2>&1
  tail -100 review-recording/logcat-live.txt >>"$LOG" 2>/dev/null
  ls -l review-recording/
  exit 1
fi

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
a shell pkill -INT screenrecord
sleep 5
timeout 60 adb pull /sdcard/review.mp4 "$RAW" >>"$LOG" 2>&1
echo "pull rc=$?" >>"$LOG"
ls -l review-recording/ | tee -a "$LOG"
timeout 20 adb exec-out screencap -p > review-recording/19-final.png
ls -l review-recording/19-final.png
timeout 30 adb logcat -d -v time > review-recording/logcat.txt
grep -A5 "FATAL EXCEPTION" review-recording/logcat.txt | head -30
alive end
if [ -s "$RAW" ]; then
  echo "RECORDING_OK $(stat -c%s "$RAW") bytes"
  exit 0
fi
echo "::error::screenrecord produced no file"
exit 1
