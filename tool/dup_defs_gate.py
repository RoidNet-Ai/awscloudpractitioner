# -*- coding: utf-8 -*-
"""Fail when two modules in one app define the same top-level list.

WHY THIS EXISTS. A generator that execs two modules which both define F gets the
second one and silently ignores the first, and a tool that reads the other file
gets a different answer. That is how fallprotectionbasics came to hold three copies
of one quiz: fp_quiz.py's first list was dead code shadowed by a second, and
fp_meta.py carried a third copy that the template's regen --check reads, so a fix
applied to fp_quiz.py alone still rendered the old string.

One list, one home. A module that needs another module's list imports or execs it,
it does not carry a copy.

    python3 tool/dup_defs_gate.py [APP_ROOT]

Exit 0 clean, 1 on findings, 2 when scripts/ is missing. Stdlib only.
"""

# Bump when this gate learns a shape it could not judge before: every declaration
# naming the old value goes STALE and has to be re-checked.
GATE_VERSION = '2'
import ast
import io
import os
import sys


def list_defs(path):
    """Top-level names assigned a list or tuple literal in this module."""
    try:
        tree = ast.parse(io.open(path, encoding='utf-8').read(), filename=path)
    except SyntaxError as e:
        print('note: %s does not parse (%s), so it was not scanned' % (path, e))
        return set()
    names = set()
    for node in tree.body:
        if not isinstance(node, ast.Assign):
            continue
        if not isinstance(node.value, (ast.List, ast.Tuple)):
            continue
        for t in node.targets:
            if isinstance(t, ast.Name):
                names.add(t.id)
    return names


def main():
    app = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
    d = os.path.join(app, 'scripts')
    if not os.path.isdir(d):
        import gate_scope
        sys.exit(gate_scope.declare_or_fail(app, 'dup_defs', GATE_VERSION,
            'FAIL duplicate-definitions: %s has no scripts/, so there is nothing to scan' % app))
        return 2
    owners = {}
    for name in sorted(os.listdir(d)):
        if not name.endswith('.py'):
            continue
        if name.startswith('generate'):
            continue          # the generator authors nothing itself; it execs modules
        p = os.path.join(d, name)
        for ident in list_defs(p):
            owners.setdefault(ident, []).append(name)
    dupes = {k: v for k, v in owners.items() if len(v) > 1}
    if dupes:
        print('FAIL duplicate-definitions: %d name(s) defined as a list in more than one module'
              % len(dupes))
        for k in sorted(dupes):
            print('  %s: %s' % (k, ', '.join(dupes[k])))
        print('Keep one home and have the other module read it.')
        return 1
    print('duplicate-definitions clean: %d list names, each defined once (%s)'
          % (len(owners), os.path.basename(app.rstrip('/'))))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
