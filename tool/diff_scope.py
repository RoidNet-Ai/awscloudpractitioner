# -*- coding: utf-8 -*-
"""Decide whether a staged diff is tooling-only.

A tooling-only commit is allowed to skip the content legs, and the only thing that
earns it is the diff itself: every staged path sits under tool/ or .github/, and no
rename crosses that boundary. A commit message that says "tooling" earns nothing.

Reads `git diff --cached --name-status -M` on stdin.
Exit 0: tooling-only, safe to commit without the content legs.
Exit 1: content paths staged, so the full gate applies.
Exit 2: the diff cannot be classified (unmerged entry, rename across the boundary).
"""
import sys

TOOLING_PREFIXES = ('tool/', '.github/')


def classify(lines):
    """Return (paths, outside, problems) for staged name-status lines."""
    paths, problems = [], []
    for raw in lines:
        line = raw.rstrip('\n')
        if not line.strip():
            continue
        parts = line.split('\t')
        status, names = parts[0], [p for p in parts[1:] if p]
        if status.startswith('U') or status == 'XX':
            problems.append('unmerged or unknown status %r on %s' % (status, ', '.join(names)))
        if status.startswith('R') or status.startswith('C'):
            if len(names) < 2:
                problems.append('rename or copy without both paths: %r' % line)
            elif not all(n.startswith(TOOLING_PREFIXES) for n in names):
                problems.append('rename crosses the tooling boundary: %s -> %s' % (names[0], names[1]))
        paths.extend(names)
    outside = [p for p in paths if not p.startswith(TOOLING_PREFIXES)]
    return paths, outside, problems


def main():
    paths, outside, problems = classify(sys.stdin.read().splitlines())
    if problems:
        for p in problems:
            print('problem: %s' % p)
        sys.exit(2)
    if not paths:
        print('nothing staged, so there is nothing to classify')
        sys.exit(1)
    if outside:
        print('CONTENT: %d of %d staged path(s) are outside tool/ and .github/, so the full content '
              'gate applies: %s' % (len(outside), len(paths), ', '.join(outside[:12])))
        sys.exit(1)
    print('TOOLING-ONLY: all %d staged path(s) are under tool/ or .github/: %s'
          % (len(paths), ', '.join(paths[:12])))
    sys.exit(0)


if __name__ == '__main__':
    main()
