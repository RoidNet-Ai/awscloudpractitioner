# -*- coding: utf-8 -*-
"""Refuse to write a strings table that drops keys the committed file already has.

A generator that rebuilds lib/core/strings.dart from a module thinner than the shipped
table deletes content silently: breastfeedingbasics' module carries 18 of 34 lessons, so
one hand-run generator replaced half the app users read. The gate refuses such a commit,
but a hand-run generator never reaches the gate. This is the refusal at the moment of
damage: print the lost keys by name and exit non-zero instead of writing.

Override, for a deletion that is intended, is `--allow-shrink` on the generator's command
line plus the reason in the commit message. The gate still sees the diff.
"""
import io
import re
import sys

# Table entries are rendered as "    'key': value," inside the _en and _ar maps.
KEY = re.compile(r"^    '([^']+)':", re.M)
FLAG = '--allow-shrink'
SHOWN = 12


def lost_keys(old_text, new_text):
    """Keys present in the committed table and absent from the new one."""
    return sorted(set(KEY.findall(old_text)) - set(KEY.findall(new_text)))


def guard(path, text, argv):
    """Return text unchanged, or exit non-zero naming the keys the write would delete."""
    if FLAG in argv:
        return text
    try:
        with io.open(str(path), encoding='utf-8') as fh:
            old = fh.read()
    except (IOError, OSError):
        return text
    lost = lost_keys(old, text)
    if not lost:
        return text
    sys.stderr.write(
        'SHRINK GUARD: this run would delete %d table key(s) that %s already has, so nothing '
        'was written. The module behind this generator is thinner than the shipped table.\n'
        % (len(lost), path))
    sys.stderr.write('  lost: %s%s\n' % (', '.join(lost[:SHOWN]),
                                         '' if len(lost) <= SHOWN else ' ... (%d total)' % len(lost)))
    sys.stderr.write('  If the deletion is intended, rerun with %s and say why in the commit '
                     'message; otherwise bring the module up to the table first.\n' % FLAG)
    raise SystemExit(3)
