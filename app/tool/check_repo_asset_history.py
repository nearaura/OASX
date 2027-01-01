"""Check file additions and modifications in each Git commit of an asset range."""

import argparse
import json
from pathlib import Path, PurePosixPath
import subprocess


def git(*args, input_data=None):
    return subprocess.run(
        ['git', *args], input=input_data, check=True, stdout=subprocess.PIPE,
    ).stdout


def changed_blobs(revision):
    for entry in git('rev-list', '--reverse', '--parents', revision).splitlines():
        commit, *parents = entry.decode('ascii').split()
        trees = [parents[0], commit] if parents else ['--root', commit]
        records = git(
            'diff-tree', '--no-commit-id', '-r', '--no-renames',
            '--diff-filter=AMT', '--raw', '-z', *trees,
        ).split(b'\0')
        for metadata, path in zip(records[::2], records[1::2]):
            _, mode, _, oid, _ = metadata.split()
            if mode.startswith(b'100'):
                yield commit, oid, path.decode('utf-8', errors='surrogateescape')


def scan(revision, policy):
    changes = list(changed_blobs(revision))
    object_ids = dict.fromkeys(oid for _, oid, _ in changes)
    sizes = git(
        'cat-file', '--batch-check=%(objectname) %(objectsize)',
        input_data=b''.join(oid + b'\n' for oid in object_ids),
    )
    size_by_oid = {oid: int(size) for oid, size in map(bytes.split, sizes.splitlines())}
    extensions = set(policy['docsImageExtensions'])
    allowed = set(policy['allowedLargeFiles'])
    limit = policy['maxBytes']
    for commit, oid, path in changes:
        suffix = PurePosixPath(path).suffix.lower()
        size = size_by_oid[oid]
        if path.startswith('docs/') and suffix in extensions:
            yield commit, path, size, 'bitmap under docs/'
        if size > limit and path not in allowed:
            yield commit, path, size, f'exceeds {limit} bytes'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base', help='Exclude the base commit and its ancestors')
    parser.add_argument('--head', default='HEAD', help='Head commit to scan')
    args = parser.parse_args()
    head = git('rev-parse', '--verify', '--end-of-options', args.head + '^{commit}').decode().strip()
    revision = head
    if args.base:
        base = git('rev-parse', '--verify', '--end-of-options', args.base + '^{commit}').decode().strip()
        revision = f'{base}..{head}'
    policy = json.loads(Path(__file__).with_name('repo_asset_policy.json').read_text(encoding='utf-8'))
    violations = list(scan(revision, policy))
    for commit, path, size, reason in violations:
        print(f'{commit[:12]} {path!r} ({size} bytes): {reason}')
    unique_paths = len({path for _, path, _, _ in violations})
    affected_commits = len({commit for commit, _, _, _ in violations})
    print(f'{len(violations)} violations in {unique_paths} paths across {affected_commits} commits.')
    return int(bool(violations))


if __name__ == '__main__':
    raise SystemExit(main())
