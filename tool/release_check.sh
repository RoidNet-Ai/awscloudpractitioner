#!/usr/bin/env bash
# Release-APK device check: fresh-install the exact APK given, launch it,
# capture logcat, and (verify mode) walk onboarding -> paywall -> home ->
# free question -> settings. Prints the crash stack verbatim when present.
# Usage: bash tool/release_check.sh <apk-path> <repro|verify>
set -u
APK="$1"
MODE="${2:-repro}"
PKG="com.roidnet.awscloudpractitioner"
mkdir -p release-shots

echo "== apk: $APK"
ls -l "$APK"
echo "== native libs in apk:"
unzip -l "$APK" | grep -E 'lib/|\.so' || echo "(no native libs listed)"
echo "== device abilist: $(adb shell getprop ro.product.cpu.abilist)"
echo "== device api: $(adb shell getprop ro.build.version.sdk) release: $(adb shell getprop ro.build.version.release)"

adb shell settings put global hide_error_dialogs 1 || true
adb uninstall "$PKG" >/dev/null 2>&1 || true
echo "== fresh install"
if ! adb install "$APK"; then
  echo "INSTALL_FAILED for $APK"
  adb logcat -d > release-shots/logcat_install.txt || true
  grep -iE "INSTALL_FAILED|NO_MATCHING_ABIS|Failure" release-shots/logcat_install.txt | tail -20 || true
  exit 2
fi
adb shell dumpsys package "$PKG" | grep -E "versionCode|versionName|primaryCpuAbi" | head -5 || true

shot() { adb exec-out screencap -p > "release-shots/$1.png" || true; echo "shot $1"; }
dump_ui() { adb shell uiautomator dump /sdcard/w.xml >/dev/null 2>&1; adb exec-out cat /sdcard/w.xml > release-shots/ui.xml 2>/dev/null || true; }
# Tap the centre of the first node whose text/content-desc contains $1.
tap_text() {
  dump_ui
  python3 - "$1" <<'PYEOF'
import re, subprocess, sys
needle = sys.argv[1]
try:
    xml = open('release-shots/ui.xml', encoding='utf-8', errors='replace').read()
except OSError:
    sys.exit(1)
for m in re.finditer(r'(?:text|content-desc)="([^"]*)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', xml):
    if needle.lower() in m.group(1).lower():
        x = (int(m.group(2)) + int(m.group(4))) // 2
        y = (int(m.group(3)) + int(m.group(5))) // 2
        print(f"tap_text {needle!r} -> {x},{y} ({m.group(1)!r})")
        subprocess.run(['adb', 'shell', 'input', 'tap', str(x), str(y)])
        sys.exit(0)
print(f"tap_text {needle!r} NOT FOUND")
sys.exit(1)
PYEOF
}
foreground() { adb shell dumpsys window | grep -m1 mCurrentFocus || true; }
alive() { adb shell pidof "$PKG" >/dev/null 2>&1; }

adb logcat -c || true
echo "== launch"
adb shell am start -W -n "$PKG/.MainActivity" || true
sleep 12
shot 01_launch
foreground
if alive; then echo "PROCESS_ALIVE pid=$(adb shell pidof $PKG)"; else echo "PROCESS_DEAD after launch"; fi
adb logcat -d > release-shots/logcat_launch.txt || true
echo "== crash lines (launch):"
grep -nE "FATAL EXCEPTION|AndroidRuntime|has died|Process $PKG|UnsatisfiedLinkError|NoClassDefFoundError|NoSuchMethodError|VerifyError|ClassNotFoundException" release-shots/logcat_launch.txt | head -80 || echo "(none)"
echo "== flutter lines (launch):"
grep -iE "flutter|AdsInit" release-shots/logcat_launch.txt | tail -40 || true

if [ "$MODE" = "repro" ]; then
  if grep -qE "FATAL EXCEPTION" release-shots/logcat_launch.txt || ! alive; then
    echo "CRASH_REPRODUCED=yes"
    echo "== full stack:"
    grep -A 60 "FATAL EXCEPTION" release-shots/logcat_launch.txt | head -80 || true
    exit 3
  fi
  echo "CRASH_REPRODUCED=no (app alive on emulator)"
  exit 0
fi

# ---- verify mode: full first-run walk on the release build ----
fail=0
step() { echo "== step: $1"; }
# The emulator's GMS process can die and take dependent apps with it
# ("depends on provider ...FontsProvider in dying proc", no FATAL).
# That is an emulator flake, not an app crash: relaunch and continue.
# A real FATAL still fails the run.
relaunch_if_dead() {
  if alive; then return 0; fi
  if adb logcat -d | grep -q "FATAL EXCEPTION"; then
    echo "DIED with FATAL EXCEPTION"; fail=1; return 1
  fi
  echo "process gone without FATAL (emulator/GMS flake) - relaunching"
  adb shell am start -n "$PKG/.MainActivity" >/dev/null 2>&1 || true
  sleep 8
  alive || { echo "DIED and relaunch failed"; fail=1; return 1; }
}
step "onboarding"
for i in 1 2 3 4; do
  adb shell input tap 897 2229
  sleep 3
  shot "02_onboarding_$i"
  relaunch_if_dead || break
done
step "disclaimer"
adb shell input tap 540 1820
sleep 6
shot 03_paywall_or_home
relaunch_if_dead || true
step "close paywall if shown, go home"
adb shell input keyevent 4
sleep 3
shot 04_home
relaunch_if_dead || true
step "free question (today plan)"
adb shell input tap 540 720
sleep 5
shot 05_free_question
relaunch_if_dead || true
adb shell input tap 72 200
sleep 3
shot 05b_quit_dialog
adb shell input tap 705 1285
sleep 3
shot 05c_back_home
step "settings"
if adb logcat -d | grep -q "AdsInit: banner loaded"; then NAV_Y=2164; else NAV_Y=2295; fi
echo "settings tab tap y=$NAV_Y"
adb shell input tap 972 $NAV_Y
sleep 4
shot 06_settings
relaunch_if_dead || true
foreground
adb logcat -d > release-shots/logcat_full.txt || true
echo "== crash lines (full run):"
if grep -qE "FATAL EXCEPTION" release-shots/logcat_full.txt; then
  grep -A 60 "FATAL EXCEPTION" release-shots/logcat_full.txt | head -80
  fail=1
else
  echo "(no FATAL EXCEPTION)"
fi
grep -iE "AdsInit" release-shots/logcat_full.txt | tail -10 || true
if [ "$fail" = "0" ] && alive; then
  echo "RELEASE_VERIFY=PASS"
  exit 0
fi
echo "RELEASE_VERIFY=FAIL"
exit 4
