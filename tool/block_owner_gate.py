
# Bump when this gate learns a shape it could not judge before: every declaration
# naming the old value goes STALE and has to be re-checked.
GATE_VERSION = '2'
#!/usr/bin/env python3
"""Report, per block, whether the shipped table was reproduced from a module or
read back from itself.

Why this exists: regen --check can report "identical" for a block that no module
owns, because the spec loader falls back to the committed table. That reads as a
green and is not one. A block that no module reproduces is a GAP: the app is not
regenerable for it, and editing the module changes nothing in the app.

Exit 0 only when every block is owned by a module.
"""
import ast
import importlib.util
import io
import os
import re
import sys
from pathlib import Path

SAMPLE_KEYS = ['sources', 'disclaimer', 'tab_learn', 'quiz_title', 'gloss_search', 'privacy_note']
PAIR = re.compile(r"'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\"")


def _norm(v):
    # The generator writes a literal dollar as \$ and an apostrophe as \' in the Dart table.
    # Apply the same normalisation to both sides so an escaping difference is never a gap.
    if v is None:
        return ''
    return v.replace('\\$', '$').replace("\\'", "'")


def _literal(regex, block):
    m = re.search(regex, block, re.M | re.S)
    if not m:
        return ''
    # findall returns '' for a non-participating group, which silently blanks every
    # double-quoted value (Dart uses double quotes for any value with an apostrophe).
    out = []
    for mm in PAIR.finditer(m.group(1)):
        out.append(mm.group(1) if mm.group(1) is not None else mm.group(2))
    txt = ''.join(out).replace('\\n', '\n')
    # Dart escapes an apostrophe as \' inside single-quoted literals; the module holds the
    # plain character, so comparing without this reports every body with an apostrophe as a gap.
    return txt.replace("\\'", "'").replace('\\\\', '\\')


def _strings_file(app):
    # Three layouts ship in this family: 104 apps keep the table at lib/core/strings.dart, 15 at
    # lib/core/l10n/strings.dart and one at lib/l10n/strings.dart. A hard-coded path made this
    # gate crash on the other sixteen - a gate that cannot find the file it judges is measuring
    # nothing while reporting red, so find the file, print which one was read, and name the
    # absence when there is none.
    import glob
    hits = sorted(glob.glob(app + '/lib/**/strings.dart', recursive=True))
    if not hits:
        return None
    pref = [h for h in hits if h.endswith('/core/strings.dart')]
    return (pref or hits)[0]


def table_blocks(app):
    f = _strings_file(app)
    if not f:
        raise SystemExit('FAIL %s: no lib/**/strings.dart, so this gate has no table to read' % app)
    return _blocks(app, f)


def _blocks(app, f):
    print('table: %s' % os.path.relpath(f, app))
    t = io.open(f, encoding='utf-8').read()
    if 'static const _en' not in t:
        import gate_scope
        why = gate_scope.reason_for(app, 'block_owner', GATE_VERSION)
        if why:
            print('NOT APPLICABLE block_owner: %s' % why)
            sys.exit(0)
        raise SystemExit('FAIL %s: %s has no static const _en block, so there is no module/table '
                         'pair to compare' % (app, os.path.relpath(f, app)))
    i = t.index('static const _en')
    j = t.index('static const _ar') if 'static const _ar' in t else len(t)
    return t[i:j], t[j:]


def module_namespace(app):
    sc = Path(app) / 'scripts'
    if not sc.is_dir():
        import gate_scope
        sys.exit(gate_scope.declare_or_fail(app, 'block_owner', GATE_VERSION,
            'FAIL %s: no scripts directory, so there is no module to compare the table against' % app))
    ns = {'D': sc, 'Path': Path, '__name__': 'gate_ns'}
    # Load exactly the modules the app's own generator loads, in the order it loads them.
    # Exec'ing every .py in scripts/ lets a stale or foreign file shadow the real module:
    # fallprotectionbasics' truncated fp_quiz_head.py defines a 28-question F that hid the
    # generator's 40-question fp_quiz.py and read as a 12-question content loss.
    gen = sorted(f for f in os.listdir(sc) if 'generate' in f and f.endswith('.py'))
    wanted = None
    if gen:
        src = io.open(sc / gen[0], encoding='utf-8').read()
        wanted = re.findall(r"exec\(\(D/'([^']+)'\)\.read_text\(\)\)", src)
    files = wanted if wanted else [f for f in sorted(os.listdir(sc)) if 'generate' not in f and f.endswith('.py')]
    for f in files:
        if not (sc / f).is_file():
            print('FAIL block-ownership: the generator execs %s but scripts/ has no such file' % f)
            raise SystemExit(1)
        try:
            exec(compile(io.open(sc / f, encoding='utf-8').read(), f, 'exec'), ns)
        except Exception as e:
            print('FAIL block-ownership: module %s failed to exec: %s: %s' % (f, type(e).__name__, e))
            raise SystemExit(1)
    return ns, sc


def all_literals(sc):
    out = []
    for f in sorted(os.listdir(sc)):
        if not f.endswith('.py'):
            continue
        try:
            tree = ast.parse(io.open(sc / f, encoding='utf-8').read())
        except SyntaxError as e:
            print('FAIL block-ownership: cannot parse %s: %s' % (f, e))
            raise SystemExit(1)
        for n in ast.walk(tree):
            if isinstance(n, ast.Constant) and isinstance(n.value, str):
                out.append(n.value)
    return out


def main(app):
    app = os.path.abspath(app)
    en, ar = table_blocks(app)
    # The generator's own statements belong in this namespace. Exec'ing the modules alone
    # fails on any app that defines a name between two exec calls (scholarshipguide's both()
    # and L, cardetailingrv's winter_content.py) and misses the rows a generator appends
    # inline, which reads as a table-only block on an app that is correct. modchain runs the
    # generators in a throwaway copy and returns what they left behind.
    ns = {}
    try:
        import modchain
        ns = modchain.build(app)
    except Exception as e:
        print('note block-ownership: modchain could not run the generators (%s); reading the modules directly' % e)
    if ns.get('F') or ns.get('L') or ns.get('Q'):
        sc = Path(app) / 'scripts'
    else:
        ns, sc = module_namespace(app)
    lits = all_literals(sc)
    joined = '\n'.join(lits)
    gaps = []

    # lessons
    ids = [m.group(1) for m in re.finditer(r"'l_([a-z][0-9]+)_t'", en)]
    def _body(v):
        if isinstance(v, (list, tuple)):
            return '\n'.join(str(x) for x in v)
        return str(v)
    L = {x[0]: _body(x[3]) for x in ns.get('L', []) if len(x) > 3}
    miss = [k for k in ids if _norm(_literal(r"^\s{4}'l_%s_b':\s*((?:(?:'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\")\s*)+)," % k, en).replace('\\n', '\n')) != _norm(L.get(k))]
    if not ids:
        print('block lessons: n/a (no lesson keys in the table)')
    elif miss:
        print('block lessons: GAP %d of %d shipped bodies are not what the module holds (first: %s)' % (len(miss), len(ids), ', '.join(miss[:5])))
        gaps.append('lessons')
    else:
        print('block lessons: module (%d of %d shipped bodies match the module)' % (len(ids), len(ids)))

    # quiz
    qs = [m.group(1) for m in re.finditer(r"'q(\d+)_a0'", en)]
    F = ns.get('F') or []
    Q = ns.get('Q') or []
    if hasattr(Q, '__len__') and len(Q) > len(F):
        F = Q
    qmiss = []
    for n in qs:
        i = int(n)
        if i >= len(F):
            qmiss.append(n)
            continue
        q = F[i]
        want = _literal(r"^\s{4}'q%s':\s*((?:(?:'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\")\s*)+)," % n, en).replace('\\n', '\n')
        if _norm(q[0]) != _norm(want):
            qmiss.append(n)
    if not qs:
        print('block quiz: n/a (no question keys in the table)')
    elif qmiss:
        print('block quiz: GAP %d of %d shipped questions are not what the module holds (first: %s)' % (len(qmiss), len(qs), ', '.join(qmiss[:5])))
        gaps.append('quiz')
    else:
        print('block quiz: module (%d of %d shipped questions match the module)' % (len(qs), len(qs)))

    # interface
    owned = []
    for k in SAMPLE_KEYS:
        v = _literal(r"^\s{4}'%s':\s*((?:(?:'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\")\s*)+)," % k, en).replace('\\n', '\n')
        if not v:
            continue
        probe = v[:60]
        if probe in joined or v in joined:
            owned.append(k)
    if not owned:
        print('block interface: GAP none of the %d sampled interface strings (%s) is present in any module, so the shipped table is the only copy' % (len(SAMPLE_KEYS), ', '.join(SAMPLE_KEYS)))
        gaps.append('interface')
    else:
        print('block interface: module (%d of %d sampled interface strings found in the modules: %s)' % (len(owned), len(SAMPLE_KEYS), ', '.join(owned)))

    if gaps:
        print('BLOCK OWNERSHIP FAIL: table-only block(s): %s. Regen cannot prove these; write the module from the shipped table.' % ', '.join(gaps))
        return 1
    print('block ownership: every block is reproduced from a module')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else '.'))
