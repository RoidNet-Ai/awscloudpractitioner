#!/bin/bash
set -uo pipefail
repo=${1:-.}
cd "$repo" || exit 1
fail=0
for f in lib pubspec.yaml android ios; do [ -e "$f" ] || { echo "GUARD FAIL: missing $f"; fail=1; }; done
# A feature that is being removed has to delete files, so a deletion is allowed when a person has
# written the exact paths into the commit message on a DELETE-OK: line. An accident cannot type that
# line, and a wrong path cannot satisfy it because every staged path has to be named exactly. Two
# ceilings stay on top so the line can never authorise a wipe: 25 files, and 10% of lib/'s file count.
del_paths=$(git diff --cached --name-status --diff-filter=D -- lib pubspec.yaml android ios 2>/dev/null | cut -f2)
del=$(printf '%s' "$del_paths" | grep -c . || true)
if [ "$del" -gt 0 ]; then
  ok=$(printf '%s\n' "${CIG_MSG:-}" | grep -m1 '^DELETE-OK:' | sed 's/^DELETE-OK://' || true)
  if [ -z "$ok" ]; then
    echo "GUARD FAIL: $del staged deletes in lib/pubspec/android/ios and no DELETE-OK: line names them"
    fail=1
  else
    for p in $del_paths; do
      case " $ok " in
        *" $p "*) ;;
        *) echo "GUARD FAIL: $p is staged for deletion but the DELETE-OK: line does not name it"; fail=1 ;;
      esac
    done
    libcount=$(git ls-files lib | wc -l)
    [ "$del" -le 25 ] || { echo "GUARD FAIL: $del deletions is above the ceiling of 25"; fail=1; }
    [ "$del" -le $((libcount / 10 + 1)) ] || { echo "GUARD FAIL: $del deletions is above 10% of lib/'s $libcount files"; fail=1; }
  fi
fi
cur=$(git ls-files | wc -l)
base=$(git ls-tree -r --name-only origin/main 2>/dev/null | wc -l)
if [ "$base" -eq 0 ]; then echo "GUARD FAIL: cannot read origin/main tree, so the half-tree check did not run"; fail=1; fi
if [ "$base" -gt 0 ] && [ "$cur" -lt $((base/2)) ]; then echo "GUARD FAIL: tree $cur files is under half of origin/main $base"; fail=1; fi
work=$(git diff --name-status --diff-filter=D -- lib pubspec.yaml android ios 2>/dev/null | wc -l)
[ "$work" -eq 0 ] || { echo "GUARD FAIL: $work unstaged deletes in lib/pubspec/android/ios"; fail=1; }
# The gate copies in tool/ must be the ones the template ships. A stale copy does not fail, it
# answers a different question quietly, and three repos did exactly that on Dec 11 2026. The pin
# check fetches the template, so an unreachable template is UNMEASURED and this guard refuses it
# rather than passing on a comparison that never happened.
if [ -f tool/gate_pin_check.py ]; then
  python3 tool/gate_pin_check.py --app . || fail=1
else
  echo "GUARD FAIL: tool/gate_pin_check.py is missing, so the gate copies were not compared with the template"
  fail=1
fi
[ "$fail" -eq 0 ] && echo "GUARD OK ($cur files, origin/main $base)"
exit $fail
