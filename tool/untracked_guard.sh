#!/usr/bin/env bash
# Refuse to commit while the tree holds files nobody staged.
#
# A commit labelled as one change should carry that change and nothing else. Twice on
# 2026-12-11 a `git add -A` swept untracked work into a commit that had nothing to do with
# it - once a test for behaviour the app did not have yet, once a helper file - and both
# times CI found it after the fact rather than the commit finding it before.
#
# This runs before the gates and names every path it found, because a refusal that does not
# say which file caused it teaches nothing and gets worked around.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 2
untracked=$(git ls-files --others --exclude-standard)
if [ -n "$untracked" ]; then
  echo "REFUSED: the tree holds untracked files, so a commit here could sweep in work that is not part of this change:"
  printf '%s\n' "$untracked" | sed 's/^/  /'
  echo "What to do: if it belongs in the repo, stage it by name - git add <path> - because this"
  echo "commit is supposed to carry it; if it does not belong in the repo, add a .gitignore line"
  echo "or delete it. There is no bypass flag, on purpose: a guard that can be skipped is the"
  echo "thing that let two commits today carry work nobody meant to commit."
  exit 1
fi
echo "untracked files: none"
