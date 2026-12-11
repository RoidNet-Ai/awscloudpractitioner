"""A check that can be turned off must fail the check that consumes it.

regen holds the chrome-owned swap off for a byte-identity proof. If that state lived in the
environment alone, any caller could turn a red gate green by exporting a variable, and a printed
warning is exactly the evidence a later reader skips. So regen writes the state as a field and this
gate reads it: a run that measured with the swap off, without declaring --proof on its own command
line, is not a green gate no matter what regen exited with.

Reads the regen log. Exit 0 only for a shipping render, or for a proof run that declared itself.
"""
import json
import sys

MARK = 'CHROME_OWNED_STATE '


def verdict(log_text):
    """(exit_code, message) for one regen log."""
    states = [l for l in log_text.splitlines() if l.startswith(MARK)]
    if not states:
        return 1, ('FAIL chrome-owned: the regen run reported no chrome-owned state, so this leg '
                   'cannot tell whether it measured a shipping render or a proof one')
    try:
        state = json.loads(states[-1][len(MARK):])
    except ValueError:
        return 1, ('FAIL chrome-owned: the chrome-owned state line is not JSON: %s'
                   % states[-1][:200])
    if state.get('chrome_owned') and not state.get('proof'):
        return 0, 'chrome-owned: on (a shipping render)'
    if state.get('proof') and not state.get('chrome_owned'):
        return 0, ('chrome-owned: off, declared --proof (a byte-identity proof, not a shipping '
                   'render)')
    return 1, ('FAIL chrome-owned: this render ran with the chrome-owned swap off and did not '
               'declare --proof (chrome_owned=%r proof=%r), so it is not a green gate'
               % (state.get('chrome_owned'), state.get('proof')))


if __name__ == '__main__':
    if len(sys.argv) > 1:
        text = open(sys.argv[1], encoding='utf-8', errors='replace').read()
    else:
        text = sys.stdin.read()
    code, message = verdict(text)
    print(message)
    raise SystemExit(code)
