#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Adjacent-literal gate.

Python joins two string literals that sit next to each other with no comma:

    ['... وعدد السجائر اليومية معًا.'
     'والسيجار والغليون يزيدان الخطر أيضًا، ...']

The two paragraphs silently become one sentence and the paragraph break is lost.
Nothing else notices: the rendered table is faithful to a module that is already
wrong, so regen reports identical, the answer-key gate passes and analyze passes.

    python3 tool/source_join_gate.py [app_dir]    # exit 0 clean, 1 on any join

Every adjacent pair of string literals in scripts/*.py is reported with the file,
the line and both fragments, plus the nearest lesson id when one can be found.
"""
import io
import os
import re
import sys
import tokenize

SKIP = {tokenize.NL, tokenize.NEWLINE, tokenize.INDENT, tokenize.DEDENT,
        tokenize.COMMENT, tokenize.ENCODING, tokenize.ENDMARKER}


def _lesson_id(text, offset):
    head = text[:offset]
    found = None
    for m in re.finditer(r"\(\s*'([a-z][0-9]{1,2})'\s*,", head):
        found = m.group(1)
    return found


def scan_file(path):
    text = io.open(path, encoding='utf-8').read()
    joins = []
    prev = None
    with open(path, 'rb') as fh:
        for tok in tokenize.tokenize(fh.readline):
            if tok.type in SKIP:
                continue
            if tok.type == tokenize.STRING and prev is not None and prev.type == tokenize.STRING:
                # A continuation of a word starts with the suffix itself ("'s cigarettes"),
                # so a lowercase letter or punctuation after the quote is the apostrophe
                # workaround. A capital or an Arabic letter is a new sentence, which means
                # the paragraph break was lost.
                nxt = tok.string.lstrip('\'"')[:1]
                if nxt and (nxt.isupper() or '\u0600' <= nxt <= '\u06FF'):
                    start = sum(len(l) for l in text.splitlines(True)[:prev.start[0] - 1]) + prev.start[1]
                    joins.append((tok.start[0], _lesson_id(text, start),
                                  prev.string[:70], tok.string[:70]))
            prev = tok
    return joins


def main():
    app = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    label = os.path.basename(app.rstrip('/'))
    scripts = os.path.join(app, 'scripts')
    if not os.path.isdir(scripts):
        print('no scripts directory: adjacent-literal gate not applicable')
        return 0
    files = sorted(os.path.join(scripts, f) for f in os.listdir(scripts) if f.endswith('.py'))
    problems = []
    for path in files:
        for line, lid, a, b in scan_file(path):
            problems.append('%s:%d%s\n      %s\n      %s'
                            % (os.path.basename(path), line, (' lesson ' + lid) if lid else '', a, b))
    if problems:
        print('FAIL %s: %d adjacent string literals joined with no comma' % (label, len(problems)))
        for p in problems[:12]:
            print('  ' + p)
        if len(problems) > 12:
            print('  ... %d more' % (len(problems) - 12))
        return 1
    print('ok %s: no adjacent string literals in %d script files' % (label, len(files)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
