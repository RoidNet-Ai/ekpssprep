#!/usr/bin/env bash
# App Review screen recording (Guideline 2.1): cold launch -> onboarding ->
# home/subjects with free counts -> free question + explanation -> mock exam
# (Pro locked) -> paywall -> settings. Human-like pacing: varied pauses and
# slow swipes. Airplane mode like the proven device smoke (billing/ads
# unreachable must keep free open and paid locked; paywall still explains
# Pro). Fixed coordinates for the Pixel 5 profile (1080x2340); Flutter
# exposes no uiautomator text here and dumps hang, so no dump-based taps.
set +e
mkdir -p review-recording
PKG=com.roidnet.ekpssprep

adb wait-for-device
adb shell settings put global window_animation_scale 1
adb shell settings put global transition_animation_scale 1
adb shell settings put global animator_duration_scale 1
adb shell cmd connectivity airplane-mode enable || adb shell settings put global airplane_mode_on 1
sleep 3

adb uninstall $PKG || true
adb install build/app/outputs/apk/debug/app-debug.apk || exit 1
adb logcat -c

shot() { adb exec-out screencap -p > "review-recording/$1.png"; ls -l "review-recording/$1.png"; }
alive() { adb shell pidof $PKG >/dev/null && echo "alive: $1" || echo "DEAD: $1"; }
swipe_up() { adb shell input swipe 540 1750 540 950 650; }
swipe_down() { adb shell input swipe 540 950 540 1750 650; }

echo "=== start recording, cold launch ==="
adb shell "screenrecord --bit-rate 4000000 --time-limit 170 /sdcard/review.mp4 > /sdcard/screenrecord.log 2>&1" &
sleep 2
adb shell am start -n $PKG/.MainActivity
sleep 9
shot 01-onboarding; alive onboarding

echo "=== onboarding Next, Next, Start ==="
sleep 2.4
adb shell input tap 540 2100
sleep 3.2
shot 02-onboarding-2
adb shell input tap 540 2100
sleep 2.8
shot 03-onboarding-3
adb shell input tap 540 2100
sleep 6
shot 04-home; alive home

echo "=== browse subjects (free counts) ==="
swipe_up; sleep 2.8
shot 05-subjects-scroll
swipe_down; sleep 2.4
shot 06-home-again

echo "=== open Turkish subject, first free question ==="
adb shell input tap 540 1280
sleep 4
shot 07-question-list; alive list
swipe_up; sleep 2.6
shot 08-list-scroll
swipe_down; sleep 2.2
adb shell input tap 540 620
sleep 4
shot 09-question; alive question

echo "=== answer and read explanation ==="
sleep 2.8
adb shell input tap 340 1180
sleep 4.5
shot 10-explanation
swipe_up; sleep 3.2
shot 11-explanation-scroll
adb shell input keyevent 4
sleep 2.6
adb shell input keyevent 4
sleep 3
shot 12-back-home; alive back-home

echo "=== mock exam (Pro locked) then paywall ==="
adb shell input tap 324 2120
sleep 4
shot 13-mock-locked; alive mock
adb shell input tap 540 1450
sleep 6
shot 14-paywall; alive paywall
swipe_up; sleep 3.4
shot 15-paywall-scroll
swipe_up; sleep 3
shot 16-paywall-scroll-2

echo "=== close paywall, settings ==="
adb shell input keyevent 4
sleep 2.8
adb shell input tap 972 2120
sleep 4
shot 17-settings; alive settings
swipe_up; sleep 3
shot 18-settings-scroll
sleep 2

echo "=== stop recording ==="
adb shell pkill -INT screenrecord
sleep 5
adb shell ls -l /sdcard/review.mp4 /sdcard/screenrecord.log
adb pull /sdcard/review.mp4 review-recording/ekpssprep-review-recording.mp4
adb pull /sdcard/screenrecord.log review-recording/screenrecord.log
adb logcat -d -v time > review-recording/logcat.txt
grep -A5 "FATAL EXCEPTION" review-recording/logcat.txt | head -30
ls -l review-recording/
alive end
