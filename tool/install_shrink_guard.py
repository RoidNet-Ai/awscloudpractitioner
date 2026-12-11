# -*- coding: utf-8 -*-
"""Route an app generator's strings.dart write through the shrink guard.

Usage: python3 install_shrink_guard.py <app dir>
Idempotent: a generator that already carries the guard is left alone.
"""
import io
import re
import sys
from pathlib import Path

MARK = '_sg_guard'

PRELUDE = '''# Shrink guard (template): a generator run must never delete table keys the committed file has.
import importlib.util as _ilu, pathlib as _pl, sys as _sys
_sg_path = _pl.Path(__file__).resolve().parent.parent / 'tool' / 'shrink_guard.py'
if not _sg_path.is_file():
    raise SystemExit('SHRINK GUARD MISSING: %s is absent, so this run could delete table keys '
                     'silently. Reinstall the gate set: bash tool/commit_if_green.sh "tool: '
                     'reinstall the template gate set" tool/' % _sg_path)
_sg_spec = _ilu.spec_from_file_location('shrink_guard', str(_sg_path))
_sg = _ilu.module_from_spec(_sg_spec)
_sg_spec.loader.exec_module(_sg)
def _sg_guard(_path, _text):
    return _sg.guard(_path, _text, _sys.argv)
'''


def patch_file(path):
    text = io.open(str(path), encoding='utf-8').read()
    if MARK in text:
        return 'already guarded'
    lines = text.splitlines(True)
    hits = [i for i, ln in enumerate(lines) if re.match(r'\s*p\.write_text\(', ln)]
    if not hits:
        return 'no p.write_text( line, nothing patched'
    for i in reversed(hits):
        ln = lines[i].rstrip('\n')
        if not ln.rstrip().endswith(')'):
            return 'write call spans lines, refusing to guess: %s' % ln.strip()[:80]
        ln = ln.replace('p.write_text(', 'p.write_text(_sg_guard(p, ', 1) + ')'
        lines[i] = ln + '\n'
    first = hits[0]
    lines.insert(first, PRELUDE)
    io.open(str(path), 'w', encoding='utf-8').write(''.join(lines))
    return 'guarded %d write call(s)' % len(hits)


def main():
    app = Path(sys.argv[1]).resolve()
    gen = sorted(p for p in (app / 'scripts').glob('generate*.py'))
    if not gen:
        print('no generate*.py in %s/scripts' % app)
        return 1
    for p in gen:
        print('%s: %s' % (p.name, patch_file(p)))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
