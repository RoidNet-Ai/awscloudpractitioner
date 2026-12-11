#!/usr/bin/env bash
# Prove a push landed by reading the remote tip, not by trusting git's own output.
#
# Usage: tools/gates/push_proof.sh [commit] [remote] [branch]
#   defaults: commit=HEAD, remote=origin, branch=main
#
# A near-miss on 2026-12-11: a merge attempt printed MERGED and pushed nothing, because the
# branch ref had not been fetched and the && chain still ran the push at main's old tip. The
# remote was unchanged so nothing broke, but the output said the work was there and it was
# not. git printing "-> main" is not the fact; the fact is what origin's ref says afterwards.
#
# Exit 0 when origin/<branch> is the commit you meant to send, 1 when it is not (naming both
# tips), 2 when the remote cannot be read at all - which is also a failure, because an
# unreadable remote proves nothing.
set -uo pipefail
want=$(git rev-parse "${1:-HEAD}" 2>/dev/null) || { echo "REFUSED: cannot resolve the commit you believe you sent"; exit 2; }
remote=${2:-origin}
branch=${3:-main}
# Read the tip straight off the remote rather than through a local tracking ref: a tracking
# ref only exists if a fetch happened to create it, and a stale one would answer a question
# about the past while looking like an answer about now.
have=$(git ls-remote "$remote" "refs/heads/$branch" 2>/dev/null | cut -f1) || {
  echo "REFUSED: cannot read $remote, so the push is unproven"
  exit 2
}
if [ -z "$have" ]; then
  echo "REFUSED: $remote has no branch $branch, so the push is unproven"
  exit 2
fi
if [ "$want" = "$have" ]; then
  echo "PUSH PROVEN: $remote/$branch is $have"
  exit 0
fi
echo "REFUSED: $remote/$branch is $have, but you believe you sent $want"
echo "The push did not land, whatever git printed. Fetch, check the branch ref, and push again."
exit 1
