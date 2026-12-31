"""Builds the release zip from the committed files (never the working tree).

    python tools/build_release.py 1.0.1          from HEAD
    python tools/build_release.py 1.0.1 v1.0.1   from a tag or commit

Writes ThatLuckyBastard-<version>.zip in the repo root: the addon's folder
and nothing else, as git holds it (LF line ends). Refuses when the
committed .toc says another version or lists a file that is not there.
Prints the file count, the size and the sha256, to compare with the
release's asset afterwards.
"""
import hashlib
import os
import re
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = 'ThatLuckyBastard'


def git(*args):
    return subprocess.run(['git'] + list(args), cwd=ROOT, capture_output=True, check=True).stdout


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    version, ref = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else 'HEAD')
    paths = git('ls-tree', '-r', '--name-only', ref, FOLDER + '/').decode('utf-8').splitlines()
    files = {p: git('show', '%s:%s' % (ref, p)) for p in paths}

    toc = files[FOLDER + '/' + FOLDER + '.toc'].decode('utf-8')
    said = re.search(r'^## Version: *(\S+)', toc, re.M)
    if not said or said.group(1) != version:
        print('The committed .toc says version %s, not %s.' % (said and said.group(1), version))
        return 1
    missing = [l.strip() for l in toc.splitlines()
               if re.match(r'^[\w./\\-]+\.(lua|xml)$', l.strip())
               and FOLDER + '/' + l.strip().replace('\\', '/') not in files]
    if missing:
        print('Listed in the .toc but not committed: ' + ', '.join(missing))
        return 1
    crlf = [p for p, data in files.items() if p.endswith(('.lua', '.toc', '.xml')) and b'\r\n' in data]
    if crlf:
        print('CRLF line ends in: ' + ', '.join(crlf))
        return 1

    stamp = git('log', '-1', '--format=%cd', '--date=format:%Y %m %d %H %M %S', ref).decode().split()
    out = os.path.join(ROOT, '%s-%s.zip' % (FOLDER, version))
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for p in sorted(files):
            info = zipfile.ZipInfo(p, tuple(int(x) for x in stamp))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            z.writestr(info, files[p])
    data = open(out, 'rb').read()
    print('%s: %d files, %d bytes' % (os.path.basename(out), len(files), len(data)))
    print('sha256 ' + hashlib.sha256(data).hexdigest())
    return 0


if __name__ == '__main__':
    sys.exit(main())
