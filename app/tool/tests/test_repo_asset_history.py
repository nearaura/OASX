import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / 'check_repo_asset_history.py'
POLICY = json.loads(SCRIPT.with_name('repo_asset_policy.json').read_text(encoding='utf-8'))


class RepoAssetHistoryTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = Path(temp.name)
        self.git('init', '-q')
        self.git('config', 'user.name', 'History Guard Test')
        self.git('config', 'user.email', 'guard@example.invalid')
        self.git('config', 'commit.gpgsign', 'false')
        self.git('commit', '--allow-empty', '-qm', 'base')
        self.base = self.git('rev-parse', 'HEAD').strip()

    def git(self, *args):
        return subprocess.check_output(['git', *args], cwd=self.repo, text=True)

    def commit_file(self, name, data):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        self.git('add', '--', name)
        self.git('commit', '-qm', name)
        return self.git('rev-parse', '--short=12', 'HEAD').strip()

    def scan(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), '--base', self.base, *args],
            cwd=self.repo, capture_output=True, text=True,
        )

    def test_reports_bad_commit_even_after_asset_is_deleted(self):
        path = 'docs/research/Preview Image.GIF'
        bitmap_commit = self.commit_file(path, b'gif fixture')
        oversize_commit = self.commit_file('assets/source.png', b'x' * (POLICY['maxBytes'] + 1))
        self.git('rm', '-q', '--', path, 'assets/source.png')
        self.git('commit', '-qm', 'remove both assets')

        result = self.scan()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(f"{bitmap_commit} '{path}' (11 bytes): bitmap under docs/", result.stdout)
        self.assertIn(f"{oversize_commit} 'assets/source.png' (524289 bytes): exceeds", result.stdout)

    def test_allows_docs_svg_app_png_and_legacy_path(self):
        self.commit_file('docs/diagram.svg', b'<svg/>')
        self.commit_file('app/assets/source.png', b'x' * POLICY['maxBytes'])
        self.commit_file(POLICY['allowedLargeFiles'][0], b'x' * (POLICY['maxBytes'] + 1))
        result = self.scan()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_excludes_commits_already_in_base(self):
        self.commit_file('docs/old.png', b'legacy fixture')
        self.base = self.git('rev-parse', 'HEAD').strip()
        self.commit_file('docs/new.md', b'text')
        result = self.scan()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == '__main__':
    unittest.main()
