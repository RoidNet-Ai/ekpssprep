#!/usr/bin/env bash
# Device smoke test, run inside the Android emulator step of
# .github/workflows/device_test.yml. Kept as a file because the emulator
# runner executes script lines one by one in separate shells, which would
# lose variables and line continuations.
#
# Order matters: the adb install/launch smoke runs FIRST so screenshots and
# logcat evidence exist even if an integration test hangs; each integration
# file then runs under a hard timeout for the same reason.
set +e
mkdir -p device-evidence
STATUS=0

adb wait-for-device
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0

echo "=== fresh install of the debug APK, airplane mode on ==="
# Billing unreachable must not unlock paid content or lock free content.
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

echo "=== mock tab (Pro lock) and settings (language/theme dropdowns) ==="
adb shell input tap 324 2120
sleep 4
adb exec-out screencap -p > device-evidence/05-mock-locked.png
adb shell input tap 972 2120
sleep 4
adb exec-out screencap -p > device-evidence/06-settings.png
adb shell uiautomator dump /sdcard/ui.xml
adb pull /sdcard/ui.xml device-evidence/ui-settings.xml
adb shell dumpsys activity activities > device-evidence/activity.txt 2>&1
adb logcat -d -v time > device-evidence/logcat.txt
adb shell cmd connectivity airplane-mode disable || adb shell settings put global airplane_mode_on 0

echo "=== smoke assertions ==="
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

if [ "$RUN_INTEGRATION" != "true" ]; then
  # The smoke above is real evidence, but this job exists to walk the app. A
  # green run that skipped the walk reads as proof it did not produce, so it
  # fails, and the evidence is still uploaded.
  echo "::error::integration tests were turned off for this dispatch, so this job does not report success. Dispatch with run_integration=true."
  echo "=== smoke only: the walk did not run ==="
  ls -l device-evidence/
  echo "device test status: 1 (walk skipped)"
  exit 1
fi
echo "=== integration test: onboarding flow ==="
timeout --signal=TERM 420 flutter test integration_test/onboarding_flow_test.dart \
  -d emulator-5554 --dart-define-from-file=revenuecat.dart_defines.json \
  2>&1 | tee device-evidence/integration_onboarding.log
if [ "${PIPESTATUS[0]}" -ne 0 ]; then
  echo "::error::onboarding integration test failed or timed out"
  STATUS=1
  adb exec-out screencap -p > device-evidence/07-onboarding-failure.png || true
  adb logcat -d -v time > device-evidence/logcat_onboarding_failure.txt || true
fi

echo "=== integration test: free-tier gating ==="
timeout --signal=TERM 600 flutter test integration_test/gating_flow_test.dart \
  -d emulator-5554 --dart-define-from-file=revenuecat.dart_defines.json \
  2>&1 | tee device-evidence/integration_gating.log
if [ "${PIPESTATUS[0]}" -ne 0 ]; then
  echo "::error::gating integration test failed or timed out"
  STATUS=1
  adb exec-out screencap -p > device-evidence/08-gating-failure.png || true
  adb logcat -d -v time > device-evidence/logcat_gating_failure.txt || true
fi

# A walk that was asked for has to have produced test results. If flutter test
# died before running anything, the two logs exist and say nothing, and a green
# job would claim a walk that never happened.
for f in device-evidence/integration_onboarding.log device-evidence/integration_gating.log; do
  if [ ! -s "$f" ]; then
    echo "::error::$f is empty: the walk did not run"
    STATUS=1
  elif ! grep -qE "All tests passed|Some tests failed|[0-9]+ tests? passed|\+[0-9]+ ?-[0-9]+" "$f"; then
    echo "::error::$f carries no test result line, so the walk cannot be read as having run"
    STATUS=1
  fi
done

ls -l device-evidence/
echo "device test status: $STATUS"
exit $STATUS
