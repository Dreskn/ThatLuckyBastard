"""Runs every test suite and the static check, as GitHub does at each push.

    python tools/run_all.py            every tests/test_*.lua, then luacheck
    python tools/run_all.py share ui   only the suites whose name has a word given
    python tools/run_all.py -v         also print each suite's own output

Needs Python 3 with lupa (pip install lupa), which carries Lua 5.1.
Exit code 1 when a suite or the static check fails.
"""
import glob
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, 'ThatLuckyBastard')
TESTS = os.path.join(ROOT, 'tests')


def run(cmd):
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding='utf-8', errors='replace')
    return p.returncode, (p.stdout or '') + (p.stderr or '')


def suite(path):
    code, out = run([sys.executable, os.path.join(TESTS, 'run_tests.py'), ADDON, path])
    lines = out.splitlines()
    fails = [l for l in lines if l.lstrip().startswith('FAIL')]
    # A suite that raised (no FAIL line, exit 1) shows its last lines.
    if code and not fails:
        fails = lines[-5:]
    return os.path.basename(path), code, sum(1 for l in lines if l.lstrip().startswith(('ok ', 'FAIL'))), fails, out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('-')]
    verbose = '-v' in sys.argv[1:]
    suites = sorted(glob.glob(os.path.join(TESTS, 'test_*.lua')))
    if args:
        suites = [s for s in suites if any(a in os.path.basename(s) for a in args)]
    failing, checks = [], 0
    with ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 2)) as pool:
        for name, code, n, fails, out in pool.map(suite, suites):
            checks += n
            print('%-4s %s' % ('FAIL' if code else 'ok', name))
            if verbose:
                print(out)
            for line in fails:
                print('       ' + line)
            if code:
                failing.append(name)
    if not args:
        lua = sorted(glob.glob(os.path.join(ADDON, '*.lua'))) + sorted(
            glob.glob(os.path.join(ROOT, 'ThatLuckyBastard_Example', '*.lua')))
        code, out = run([sys.executable, os.path.join(TESTS, 'luacheck.py')] + lua)
        print('%-4s luacheck (%d files)' % ('FAIL' if code else 'ok', len(lua)))
        if code or verbose:
            print(out)
        if code:
            failing.append('luacheck')
    print('suites: %d, checks: %d, failing: %d%s' % (
        len(suites), checks, len(failing), failing and ' (' + ', '.join(failing) + ')' or ''))
    return 1 if failing else 0


if __name__ == '__main__':
    sys.exit(main())
