"""Option order: a regeneration may move options only when nothing a learner reads moves.

Reads the committed table and course_data.dart from git HEAD and the same files from the working
tree, then compares per question, per locale:

- the option set as a set must be identical;
- the text at the correct index must be identical;
- option strings that moved between slots are reported as information, never as a failure.

That is the invariant that carried tipover's 360 keys and physicalactivity's 120 questions: order
churn is neutral exactly when the set and the correct answer's text are unchanged. A gate that
failed on churn would be red on every app written under the count-keyed shuffle; a gate that passed
on a changed correct answer would miss the answer-key defect.

A named exception list makes a typo repair possible without loosening the rule. The app may
carry tool/option_allowlist.json: a list of entries, each with row (q47), locale (ar or en),
before, after and reason. A changed option is allowed only when every slot that differs at that
question matches an entry exactly - same row, same locale, same before, same after. Any other
change is still a failure, so the list cannot hide an unplanned reorder, and every exception is
visible as a row in the diff rather than as a gate that was switched off once.

usage: option_order_gate.py [app_dir]   -> exit 0 clean, 1 on a changed set or a changed answer
"""
import io
import os
import re
import subprocess
import sys

ALLOWED = [[]]
KV = re.compile(r"'([A-Za-z_0-9]+)':\s*(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", re.S)


def _section(text, name):
    i = text.index('static const %s' % name)
    j = text.find('static const ', i + 10)
    return text[i:] if j < 0 else text[i:j]


def _table(text):
    out = []
    for name in ('_en', '_ar'):
        d = {}
        for m in KV.finditer(_section(text, name)):
            d[m.group(1)] = m.group(2) if m.group(2) is not None else m.group(3)
        out.append(d)
    return out


def _slots(course):
    m = re.search(r'const quizCorrect = \[([^\]]*)\]', course)
    if not m:
        raise SystemExit('no quizCorrect array in course_data.dart')
    return [int(x) for x in m.group(1).split(',') if x.strip()]


def _allowlist(app):
    import json
    p = os.path.join(app, 'tool', 'option_allowlist.json')
    if not os.path.exists(p):
        return []
    try:
        rows = json.load(io.open(p, encoding='utf-8'))
    except Exception as e:
        print('note: tool/option_allowlist.json does not parse (%s), ignored' % e)
        return []
    out = []
    for r in rows if isinstance(rows, list) else []:
        if all(k in r for k in ('row', 'locale', 'before', 'after')):
            out.append(r)
    return out


def _at(app, rel):
    r = subprocess.run(['git', 'show', 'HEAD:' + rel], cwd=app, capture_output=True, text=True)
    return r.stdout


def check(app):
    app = os.path.abspath(app)
    head_s, head_c = _at(app, 'lib/core/strings.dart'), _at(app, 'lib/core/course_data.dart')
    if not head_s or not head_c:
        print('no committed table: option order not applicable')
        return 0, []
    now_s = io.open(os.path.join(app, 'lib/core/strings.dart'), encoding='utf-8').read()
    now_c = io.open(os.path.join(app, 'lib/core/course_data.dart'), encoding='utf-8').read()
    H, C = _table(head_s), _table(now_s)
    ih, ic = _slots(head_c), _slots(now_c)
    n = min(len(ih), len(ic))
    allowed_rows = _allowlist(app)
    problems, allowed, moved = [], [], 0
    for li, lang in ((0, 'en'), (1, 'ar')):
        for i in range(n):
            a = [H[li].get('q%d_a%d' % (i, j)) for j in range(4)]
            b = [C[li].get('q%d_a%d' % (i, j)) for j in range(4)]
            changed = [(j, a[j], b[j]) for j in range(4) if a[j] != b[j]]
            ok = bool(changed) and all(
                any(e['row'] == 'q%d' % i and e['locale'] == lang
                    and e['before'] == before and e['after'] == after
                    for e in allowed_rows)
                for j, before, after in changed)
            if ok:
                allowed += ['%s q%d: %d option text(s) repaired by a named exception'
                            % (lang, i, len(changed))]
                moved += 1
                continue
            if sorted(x for x in a if x is not None) != sorted(x for x in b if x is not None):
                problems.append('%s q%d: the option set changed' % (lang, i))
                continue
            if a[ih[i]] != b[ic[i]]:
                problems.append('%s q%d: the text at the correct index changed (%r -> %r)'
                                % (lang, i, a[ih[i]], b[ic[i]]))
            if a != b:
                moved += 1
    ALLOWED[0] = allowed
    return moved, problems


def main(argv):
    app = argv[1] if len(argv) > 1 else '.'
    moved, problems = check(app)
    allowed_notes = ALLOWED[0] if ALLOWED else []
    if problems:
        print('FAIL %d option-order defects' % len(problems))
        for p in problems[:10]:
            print('  ' + p)
        return 1
    for a in allowed_notes:
        print('  allowed: ' + a)
    print('OK option order: %d question-locales moved between slots, 0 option sets changed, '
          '0 correct answers changed, %d named exception row(s)' % (moved, len(allowed_notes)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
