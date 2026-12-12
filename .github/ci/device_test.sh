#!/usr/bin/env bash
# Device smoke test, run inside the Android emulator step of
# .github/workflows/device_test.yml. Kept as a file because the emulator
# runner executes script lines one by one in separate shells, which would
# lose variables and line continuations.
set +e
mkdir -p device-evidence
STATUS=0

adb wait-for-device
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0

echo "=== integration tests: onboarding flow + free-tier gating ==="
flutter test integration_test/onboarding_flow_test.dart integration_test/gating_flow_test.dart -d emulator-5554 \
  --dart-define-from-file=revenuecat.dart_defines.json \
  2>&1 | tee device-evidence/integration_test.log
if [ "${PIPESTATUS[0]}" -ne 0 ]; then
  echo "::error::integration test failed"
  STATUS=1
fi

echo "=== fresh install of the debug APK, airplane mode on ==="
# Billing unreachable must not unlock paid content or lock free content:
# the gating integration test above already ran with no entitlement; this
# fresh-install smoke additionally runs with the network off.
adb shell cmd connectivity airplane-mode enable || adb shell settings put global airplane_mode_on 1
sleep 3
adb uninstall com.roidnet.ekpssprep || true
adb install build/app/outputs/apk/debug/app-debug.apk
if [ $? -ne 0 ]; then
  echo "::error::adb install failed"
  STATUS=1
fi
adb logcat -c
adb shell am start -n com.roidnet.ekpssprep/.MainActivity
sleep 20
adb exec-out screencap -p > device-evidence/01-launch.png

echo "=== tap through onboarding (Next, Next, Start) ==="
adb shell input tap 540 2100
sleep 4
adb exec-out screencap -p > device-evidence/02-onboarding-2.png
adb shell input tap 540 2100
sleep 4
adb exec-out screencap -p > device-evidence/03-onboarding-3.png
adb shell input tap 540 2100
sleep 8
adb exec-out screencap -p > device-evidence/04-home.png

adb shell uiautomator dump /sdcard/ui.xml
adb pull /sdcard/ui.xml device-evidence/ui-home.xml
adb shell dumpsys activity activities > device-evidence/activity.txt 2>&1
adb logcat -d -v time > device-evidence/logcat.txt

echo "=== assertions ==="
grep -m1 -iE "mResumedActivity|topResumedActivity" device-evidence/activity.txt \
  | tee device-evidence/resumed.txt
if ! grep -qi "com.roidnet.ekpssprep" device-evidence/resumed.txt; then
  echo "::error::app is not the resumed activity after launch + onboarding taps"
  STATUS=1
fi
if ! adb shell pidof com.roidnet.ekpssprep > /dev/null; then
  echo "::error::app process is not alive"
  STATUS=1
fi
if grep -A5 "FATAL EXCEPTION" device-evidence/logcat.txt \
    | grep -q "com.roidnet.ekpssprep"; then
  echo "::error::fatal exception for com.roidnet.ekpssprep in logcat"
  grep -B2 -A15 "FATAL EXCEPTION" device-evidence/logcat.txt | head -60
  STATUS=1
fi

adb shell cmd connectivity airplane-mode disable || adb shell settings put global airplane_mode_on 0
ls -l device-evidence/
echo "device test status: $STATUS"
exit $STATUS
