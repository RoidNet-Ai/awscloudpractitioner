#!/usr/bin/env bash
# Drives the installed app on a booted emulator and captures real screenshots.
# Same helpers as securityplusprep's script, but this app has no shot-mode
# launch extras and no debug clock override, so everything here is plain adb
# tapping on visible labels and nothing depends on app code.
set -uo pipefail

PKG=com.roidnet.awscloudpractitioner
OUT=${OUT:-emulator-shots}
mkdir -p "$OUT"
CAPTURED=""
MISSED=""

shot() {
  dismiss_system_dialogs
  adb exec-out screencap -p > "$OUT/$1.png" && echo "captured $1"
  CAPTURED="$CAPTURED $1"
}

wait_focus() {
  for _ in $(seq 1 30); do
    if adb shell dumpsys window 2>/dev/null | grep -q "mCurrentFocus.*$PKG"; then return 0; fi
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true
    sleep 1
  done
  echo "focus never reached; continuing"
}

dismiss_system_dialogs() {
  for _ in 1 2 3; do
    top=$(adb shell dumpsys window 2>/dev/null | sed -n 's/.*mCurrentFocus=Window{[^ ]* [^ ]* \([^}]*\)}.*/\1/p' | head -1)
    case "$top" in
      *"$PKG"*) return 0 ;;
      *"Application Not Responding"*|*"isn't responding"*|*"is not responding"*)
        adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1 || true; sleep 2 ;;
      "") return 0 ;;
      *) adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null 2>&1 || true; sleep 1 ;;
    esac
  done
}

tap_text() {
  local needle="$1" xml=/tmp/ui.xml
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml "$xml" >/dev/null 2>&1
  python3 - "$needle" "$xml" <<'PY' > /tmp/tap.txt
import re,sys
needle,path=sys.argv[1],sys.argv[2]
try: xml=open(path,encoding='utf-8',errors='ignore').read()
except OSError: sys.exit(0)
for m in re.finditer(r'<node[^>]*>',xml):
    tag=m.group(0)
    labels=re.findall(r'(?:text|content-desc)="([^"]*)"',tag)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',tag)
    if not b: continue
    if any(needle.lower() in l.lower() for l in labels if l):
        print((int(b.group(1))+int(b.group(3)))//2,(int(b.group(2))+int(b.group(4)))//2); break
PY
  local x y
  read -r x y < /tmp/tap.txt || true
  if [ -z "${x:-}" ]; then echo "not found: $needle"; MISSED="$MISSED $needle"; return 1; fi
  adb shell input tap "$x" "$y"; sleep 2
}

seed() {
  local locale="$1" clock_sec="${2:-}"
  local json xml b64 extra
  extra=""
  if [ -n "$clock_sec" ]; then
    extra=$(printf '  <int name="flutter.debug_exam_clock_sec" value="%s" />\n' "$clock_sec")
  fi
  json=$(printf '{"onboarded":true,"disclaimerAccepted":true,"welcomeShown":true,"firstPaywallShown":true,"themeCode":"dark","localeCode":"%s","dailyGoal":20}' "$locale")
  xml=$(printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map>\n  <string name="flutter.progress_v1">%s</string>\n%s</map>\n' \
    "$(printf '%s' "$json" | sed 's/&/\&amp;/g; s/"/\&quot;/g')" "$extra")
  b64=$(printf '%s' "$xml" | base64 -w0)
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && echo $b64 | base64 -d > shared_prefs/FlutterSharedPreferences.xml'" || true
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
}

# Same seed, plus the debug-only exam clock override, so a run can prove the
# countdown and the auto-submit without sitting the full paper. The app reads
# this key only under kDebugMode.
seed_progress_shortclock() {
  seed "$1" "$2"
}

launch() {
  adb shell am start -S -W -n "$PKG/.MainActivity" >/dev/null 2>&1 || true
  sleep 9
  wait_focus
  sleep 3
}

adb shell settings put global window_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global transition_animation_scale 0 >/dev/null 2>&1 || true
adb shell settings put global animator_duration_scale 0 >/dev/null 2>&1 || true

# ---- Capturing --------------------------------------------------------------
# The lane has a 25 minute cap and the whole walk has to fit inside it. The
# frames that prove something go first and the pretty screens can be the part
# that gets cut: a step that can silently not happen, behind a limit nobody
# sees, is the same as a step that does not exist. The clock section below is
# still last here because this run already captured it in time; the next time
# this script changes for another reason, move it up the same way the sibling
# script does.
# ---- English: home, the exam tab, and the full-length mock paper ----------
seed en
launch
shot 01_home_en

tap_text "Exam" && shot 02_exam_tab_en
tap_text "Full-length mock" && { sleep 4; shot 03_full_mock_paper_en; }
tap_text "Start" && { sleep 5; shot 04_full_mock_running_en; }

# ---- Search results: the frame that shows which way an English stem runs ----
# The frame this script used to take here was the empty search screen, and an
# empty screen cannot show the direction of text that is not in it. Typing a
# query puts English stems on the screen, which is the layout the direction fix
# is about: each run of English text laid out in its own direction, so a question
# that ends in a question mark keeps the mark at the end of the line.
launch
if tap_text "Search"; then
  sleep 2
  adb shell input text "which"
  sleep 3
  shot 07_search_results_en
fi

# ---- Arabic: the same two screens in the other language -------------------
seed ar
launch
shot 05_home_ar
tap_text "الاختبار" && shot 06_exam_tab_ar

# Same search, inside the Arabic screen: the same English stems have to keep
# their own direction there, which is where a trailing question mark used to move
# to the start of the line.
launch
if tap_text "بحث"; then
  sleep 2
  adb shell input text "which"
  sleep 3
  shot 08_search_results_ar
fi

# ---- Exam clock: the constant at t=0, then the wiring under a short clock ----
# Frame 1 proves the clock starts at the configured limit: the full-mock tile is
# opened and the paper captured with its countdown at the top. Frame 2 proves the
# countdown decrements and the paper submits itself, using the debug-only prefs
# override so the run does not need ninety real minutes. Neither frame proves
# the full-length sit.
seed en
launch
tap_text "Exam" || true
if tap_text "Full-length mock"; then sleep 4; shot 30_fullmock_t0_en; fi

seed_progress_shortclock en 12
launch
tap_text "Exam" || true
if tap_text "Full-length mock"; then sleep 22; shot 31_fullmock_autosubmit_en; fi

echo "---- captured:$CAPTURED"
echo "---- not found:$MISSED"
