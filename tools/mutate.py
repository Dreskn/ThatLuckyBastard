"""Mutation check: does a test notice when a fix is taken out?

    python tools/mutate.py <mutations.txt>

The file lists mutations, one per block, blocks separated by a line of
three dashes:

    file: ThatLuckyBastard/Share.lua
    suites: share
    old: if part <= (want.last or 0) then
    new: if false then

`old` must be in the file exactly once. Each mutation is applied to a
copy of the addon in a temporary folder (the working tree is never
touched), the named suites are run on it, and the mutation counts as
caught when one of them fails. Exit code 1 when a mutation survives.
"""
import glob
import io
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = 'ThatLuckyBastard'


def parse(path):
    blocks = io.open(path, encoding='utf-8').read().replace('\r\n', '\n').split('\n---\n')
    for b in blocks:
        m, key = {}, None
        for line in b.split('\n'):
            head = line.split(':', 1)
            if head[0] in ('file', 'suites', 'old', 'new') and len(head) == 2:
                key = head[0]
                m[key] = head[1][1:] if head[1].startswith(' ') else head[1]
            elif key:
                m[key] += '\n' + line
        if m.get('file'):
            m['old'], m['new'] = m['old'].rstrip('\n'), m.get('new', '').rstrip('\n')
            yield m


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    survived = 0
    for i, m in enumerate(parse(sys.argv[1]), 1):
        tmp = tempfile.mkdtemp(prefix='tlb-mutant-')
        try:
            addon = os.path.join(tmp, FOLDER)
            shutil.copytree(os.path.join(ROOT, FOLDER), addon)
            target = os.path.join(tmp, m['file'].replace('/', os.sep))
            src = io.open(target, encoding='utf-8', newline='').read().replace('\r\n', '\n')
            if src.count(m['old']) != 1:
                print('%2d  SKIPPED: `old` is in %s %d times' % (i, m['file'], src.count(m['old'])))
                survived += 1
                continue
            io.open(target, 'w', encoding='utf-8', newline='').write(src.replace(m['old'], m['new']))
            caught = None
            for word in m.get('suites', '').split():
                for suite in sorted(glob.glob(os.path.join(ROOT, 'tests', 'test_*%s*.lua' % word))):
                    p = subprocess.run([sys.executable, os.path.join(ROOT, 'tests', 'run_tests.py'), addon, suite],
                                       cwd=ROOT, capture_output=True)
                    if p.returncode:
                        caught = os.path.basename(suite)
                        break
                if caught:
                    break
            first = m['old'].split('\n')[0].strip()[:60]
            print('%2d  %s  %s: %s' % (i, 'caught by ' + caught if caught else 'SURVIVED', m['file'].split('/')[-1], first))
            survived += 0 if caught else 1
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
    print('survived: %d' % survived)
    return 1 if survived else 0


if __name__ == '__main__':
    sys.exit(main())
