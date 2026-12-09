#!/usr/bin/env python3
"""Assemble pinned Anemoia source using the patches in this download."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

kit = Path(__file__).resolve().parent
records = json.loads((kit / 'source-index.json').read_text())['apps']
entries = {r['id']: r for r in records}
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('app', choices=[*entries, 'all', 'list'])
p.add_argument('--output', type=Path, default=Path('Anemoia-Source'))
a = p.parse_args()
if a.app == 'list':
    for row in records:
        print(row['id'], row['name'], row['version'], row['status'], sep='  ')
    raise SystemExit(0)

def git(*items):
    subprocess.run(['git', *map(str, items)], check=True)

out = a.output.resolve()
done = 0
for app in (entries if a.app == 'all' else [a.app]):
    row = entries[app]
    if row['status'] != 'patch_checked':
        print(f'Skipping {app}: {row["status"]}; see README.', file=sys.stderr)
        continue
    dest = out / app
    if dest.exists():
        raise SystemExit(f'Already exists, not touched: {dest}')
    u, tag, sha = [row[k] for k in ('source', 'version', 'commit')]
    if not re.fullmatch(r'https://github.com/storytold/[a-z0-9-]+(?:\.git)?', u):
        raise SystemExit('Invalid upstream URL in source index')
    if not re.fullmatch(r'v[0-9][0-9A-Za-z.\-]*', tag) or not re.fullmatch(r'[0-9a-f]{40}', sha):
        raise SystemExit('Invalid baseline in source index')
    patch = (kit / row['patch']).resolve()
    if not patch.is_relative_to(kit / 'patches') or hashlib.sha256(patch.read_bytes()).hexdigest() != row['patch_sha256']:
        raise SystemExit(f'Unexpected patch bytes: {patch.name}')
    out.mkdir(parents=True, exist_ok=True)
    git('clone', '--depth', '1', '--branch', tag, '--', u, dest)
    actual = subprocess.check_output(['git', '-C', str(dest), 'rev-parse', 'HEAD'], text=True).strip()
    if actual != sha:
        raise SystemExit(f'Source mismatch at {dest}: {actual}; no patch applied')
    git('-C', dest, 'apply', '--check', patch)
    git('-C', dest, 'apply', patch)
    done += 1
    print(f'Ready at {dest}')
raise SystemExit(0 if done else 1)
