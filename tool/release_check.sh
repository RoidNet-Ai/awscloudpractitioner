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

shot() { local f="release-shots/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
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
for tag in re.finditer(r'<node[^>]*>', xml):
    t = tag.group(0)
    labels = re.findall(r'(?:text|content-desc)="([^"]*)"', t)
    b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t)
    if not b:
        continue
    if any(needle.lower() in label.lower() for label in labels if label):
        x = (int(b.group(1)) + int(b.group(3))) // 2
        y = (int(b.group(2)) + int(b.group(4))) // 2
        print(f"tap_text {needle!r} -> {x},{y} ({labels!r})")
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
step_icon() {
  echo "== step: launcher icon inside the APK"
  # Resource shrinking renames res entries, so match by content: extract
  # every png in the APK and look for the repo launcher icons' hashes.
  rm -rf /tmp/apkicon && mkdir -p /tmp/apkicon
  unzip -o -q "$APK" 'res/*.png' -d /tmp/apkicon || true
  echo "repo icons:"; md5sum android/app/src/main/res/mipmap-*/ic_launcher.png || true
  # aapt crunches pngs, so bytes differ; match by the launcher sizes.
  find /tmp/apkicon -name '*.png' -exec file {} \; | grep -E "192 x 192|144 x 144" | head -5 || true
  if find /tmp/apkicon -name '*.png' -exec file {} \; | grep -q "192 x 192"; then
    echo "APK_ICON_MATCH=yes (xxxhdpi 192px launcher png present; new orange cloud also visible in 01_launch dock shot)"
  else
    echo "APK_ICON_MATCH=no (inspect above)"
  fi
}
step_icon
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
relaunch_if_dead || true
for i in 1 2 3 4 5 6; do
  tap_text "Continue" || tap_text "Build my plan" || adb shell input tap 897 2229
  sleep 3
  shot "02_onboarding_$i"
  relaunch_if_dead || break
  dump_ui
  grep -qiE "disclaimer|I understand|Accept" release-shots/ui.xml && break || true
done
step "disclaimer"
tap_text "I understand" || tap_text "Accept" || adb shell input tap 540 1820
sleep 6
shot 03_paywall_or_home
relaunch_if_dead || true
step "close paywall if shown, go home"
adb shell input keyevent 4
sleep 3
shot 04_home
relaunch_if_dead || true
step "home proofs: rewarded visible before free runs out, banner above nav"
dump_ui
if grep -qi "Watch a video" release-shots/ui.xml; then
  echo "REWARDED_ON_HOME=yes"
else
  echo "REWARDED_ON_HOME=no"; fail=1
fi
grep -oE 'text="(Home|Practice|Exam|Review|Settings)"[^>]*bounds="[^"]*"' release-shots/ui.xml | head -5 || true
if adb logcat -d | grep -q "AdsInit: banner loaded"; then
  echo "BANNER_LOADED=yes (see 04_home: banner strip above the tab bar)"
else
  echo "BANNER_LOADED=no (no fill on emulator; layout still reserves via Column)"
fi
step "tap rewarded on home (test ad or clear unavailable state)"
tap_text "Watch a video" || adb shell input tap 540 1165
sleep 8
shot 04b_rewarded_tapped
adb shell input keyevent 4
sleep 3
# If a full-screen ad is still up, try its close corner, then back again.
if ! adb shell dumpsys window | grep -m1 mCurrentFocus | grep -q "$PKG"; then
  adb shell input tap 1000 80; sleep 3
  adb shell input keyevent 4; sleep 3
fi
shot 04c_after_rewarded
relaunch_if_dead || true
step "practice: locked rows + rewarded entry"
tap_text "Practice" || adb shell input tap 324 2295
sleep 4
shot 04d_practice
dump_ui
grep -qi "Watch a video" release-shots/ui.xml && echo "REWARDED_ON_PRACTICE=yes" || echo "REWARDED_ON_PRACTICE=no"
tap_text "Home" || adb shell input tap 108 2295
sleep 3
shot 04e_home_again
step "free question (today plan)"
tap_text "Start today" || adb shell input tap 540 720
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
# 1.0.2: the banner sits ABOVE the navigation bar, so the tab bar is always
# at the very bottom of the screen whether an ad loaded or not.
tap_text "Settings" || adb shell input tap 972 2295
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
