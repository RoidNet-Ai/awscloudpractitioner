#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""The namespace the app's own generator builds, for the gates that need to read it.

Why this exists: a gate that reads one module assumes the app keeps its questions in
one file and that every module runs on its own. Neither holds for the course apps.
scholarshipguide appends eleven practice rows to F inside generate_sch.py itself,
between two exec calls, and loans_content.py needs L and both() from the modules the
generator ran before it. A gate that execs the modules without the generator's own
statements reports a correct app as broken, and one that reads a single *_quiz.py
compares 48 shipped questions against 29 and calls the difference a content loss.

So run the generator, in a throwaway copy, and read the namespace it produced. That
is the same namespace the app is built from, including the rows the generator computes
inline, and nothing in the working tree is touched.

    import modchain
    ns = modchain.build(app)      # dict: F, L, slots, checks, gl, ... as the generator left them
    ns['_modchain_files']         # the module files the generators exec'd, in order

Each generator runs in its own namespace, because each is its own script; the result is
merged by taking, for every name, the value from the generator that produced the most
entries for it (a longer F is a superset: the practice appends happen before the write).
"""
import io
import os
import shutil
import sys
import tempfile


def _generators(app):
    sc = os.path.join(app, 'scripts')
    if not os.path.isdir(sc):
        return []
    return [f for f in sorted(os.listdir(sc)) if f.startswith('generate') and f.endswith('.py')]


def _merge(into, ns):
    for k, v in ns.items():
        if k.startswith('__'):
            continue
        old = into.get(k)
        if old is None:
            into[k] = v
            continue
        try:
            if hasattr(v, '__len__') and hasattr(old, '__len__') and len(v) > len(old):
                into[k] = v
        except Exception:
            pass
    return into


def _porcelain(app):
    import subprocess
    try:
        r = subprocess.run(['git', '-C', app, 'status', '--porcelain'], capture_output=True, text=True)
        return r.stdout
    except Exception:
        return ''


def build(app, keep=None):
    """Run every scripts/generate*.py in a temp copy of the app; return the merged namespace.

    Returns {} when the app has no generator, so a caller can fall back rather than crash.
    """
    app = os.path.abspath(app)
    gens = _generators(app)
    if not gens:
        return {'_modchain_failed': ['(no scripts/generate*.py)']}
    before = _porcelain(app)
    tmp = tempfile.mkdtemp(prefix='modchain_')
    try:
        # Copy the whole tree, not a guessed list of directories. freightbrokerprep's
        # generate.py reads fastlane/metadata/android/en-US/title.txt, and a fixed
        # (scripts, lib, tool, assets) copy left that file behind: the generator died on
        # FileNotFoundError, the bank read as empty, and the gate fell back to exec'ing
        # added_quiz.py on its own - which cannot work, because that file is written to run
        # inside app.py's namespace. A chain that fails on a missing input is not the repo
        # failing, it is the copy being wrong.
        SKIP = {'.git', 'build', '.dart_tool', '.gradle', 'node_modules', '.idea'}
        for entry in os.listdir(app):
            if entry in SKIP:
                continue
            src = os.path.join(app, entry)
            dst = os.path.join(tmp, entry)
            if os.path.isdir(src):
                shutil.copytree(src, dst, symlinks=True)
            else:
                shutil.copy2(src, dst)
        merged = {}
        files = []
        failed = []
        cwd = os.getcwd()
        for gen in gens:
            ns = {'__file__': os.path.join(tmp, 'scripts', gen), '__name__': '__modchain__'}
            try:
                os.chdir(tmp)
                exec(compile(io.open(os.path.join(tmp, 'scripts', gen), encoding='utf-8').read(), gen, 'exec'), ns)
            except SystemExit as e:
                failed.append('%s (SystemExit %s)' % (gen, e.code))
                # a generator with a guard that refuses (a stale merged meta module, say) is
                # a real finding, but it is the run leg's to report, not this helper's to raise
                sys.stderr.write('modchain: %s exited (%s)\n' % (gen, e.code))
                continue
            except Exception as e:
                failed.append('%s (%s: %s)' % (gen, type(e).__name__, e))
                continue
            finally:
                os.chdir(cwd)
            files.append(gen)
            _merge(merged, ns)
        merged['_modchain_files'] = files
        merged['_modchain_failed'] = failed
        after = _porcelain(app)
        if after != before:
            # A gate that writes while measuring is the same defect in another costume: the run
            # happens in a throwaway copy, so a change here means something reached the real tree.
            merged['_modchain_dirty'] = True
        return merged
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == '__main__':
    ns = build(sys.argv[1] if len(sys.argv) > 1 else '.')
    print('files:', ns.get('_modchain_files'))
    for k in ('F', 'L', 'slots', 'checks', 'gl'):
        v = ns.get(k)
        print('%-8s %s' % (k, len(v) if hasattr(v, '__len__') else v))
