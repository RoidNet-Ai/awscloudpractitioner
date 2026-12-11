"""Top-level declaration guard.

A generator that rebuilds a Dart file as header plus tables silently deletes anything that
follows the tables. Two apps in this fleet ship an esExplanations block after the locale
tables, and a header-plus-tables rebuild dropped it; only `dart analyze` noticed, as an
undefined name, not as content loss. This module compares the top-level declarations in the
committed file with the ones in the regenerated file, so the run leg can refuse by name.

Usage: python3 decl_guard.py COMMITTED.dart REGENERATED.dart
Prints one lost declaration per line and exits 1 when any disappeared.
"""
import re
import sys

DECL = re.compile(
    r'^(?:const|final|var|class|enum|typedef|mixin|extension|void|dynamic|'
    r'int|double|bool|String|List|Map|Set|Future|Widget)\s+([A-Za-z_]\w*)\s*[=(<{]',
    re.M,
)


def declarations(text):
    return set(DECL.findall(text))


def lost(committed, regenerated):
    """Top-level names present in the committed file and absent from the regenerated one."""
    return sorted(declarations(committed) - declarations(regenerated))


def main(argv):
    if len(argv) != 3:
        print('usage: decl_guard.py COMMITTED.dart REGENERATED.dart')
        return 2
    with open(argv[1], encoding='utf-8') as f:
        old = f.read()
    with open(argv[2], encoding='utf-8') as f:
        new = f.read()
    gone = lost(old, new)
    if gone:
        print('lost: ' + ', '.join(gone))
        return 1
    print('kept: %d top-level declarations' % len(declarations(old)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
