"""Tests for the OAS args fixture copy tool."""

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import sync_args_fixture  # noqa: E402


def fixture_payload() -> dict:
    return {
        'version': 1,
        'task': 'DemoTask',
        'schema': {
            '$defs': {
                'Extra': {
                    'properties': {'label': {'type': 'Input', 'input': 'str'}},
                    'type': 'object',
                },
                'Target': {
                    'properties': {
                        'target_name': {'type': 'Input', 'input': 'str'},
                    },
                    'type': 'object',
                },
            },
            'properties': {
                'group': {
                    'properties': {'count': {'type': 'Input', 'input': 'int'}},
                    'type': 'object',
                },
                'extra': {'$ref': '#/$defs/Extra'},
                'targets': {
                    'type': 'array',
                    'items': {'$ref': '#/$defs/Target'},
                },
            },
            'type': 'object',
        },
        'values': {
            'DemoTask': {
                'group': {'count': 1},
                'extra': {'label': 'x'},
                'targets@0': {'target_name': 'first'},
            },
        },
    }


class ArgsFixtureSyncTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.addCleanup(self._dir.cleanup)
        self.root = Path(self._dir.name)
        self.oas_root = self.root / 'oas-checkout'
        self.schema_source = (
            self.oas_root / sync_args_fixture.SCHEMA_SOURCE_RELATIVE
        )
        self.data_source = self.oas_root / sync_args_fixture.DATA_SOURCE_RELATIVE
        self.schema_source.parent.mkdir(parents=True)
        self.target_schema = (
            self.root / 'app/assets/fixtures/args/solana/args_schema.json'
        )
        self.target_data = self.target_schema.with_name('args_data.json')
        self.manifest = self.target_schema.with_name(
            'args_fixture.manifest.json'
        )
        self._write_fixture(fixture_payload(), 'a' * 40)

    def _write_fixture(self, payload: dict, commit: str) -> None:
        schema = payload['schema']
        data = {key: value for key, value in payload.items() if key != 'schema'}
        self.schema_source.write_text(
            json.dumps(schema, ensure_ascii=False, indent=2) + '\n',
            encoding='utf-8',
        )
        self.data_source.write_text(
            json.dumps(data, ensure_ascii=False, indent=2) + '\n',
            encoding='utf-8',
        )
        self.commit = commit

    def _sync(self):
        return sync_args_fixture.sync_fixture(
            self.oas_root,
            target_schema=self.target_schema,
            target_data=self.target_data,
            manifest=self.manifest,
            oas_commit=self.commit,
        )

    def test_sync_copies_fixtures_and_writes_manifest(self):
        manifest = self._sync()

        self.assertEqual(
            self.target_schema.read_bytes(),
            self.schema_source.read_bytes(),
        )
        self.assertEqual(
            self.target_data.read_bytes(),
            self.data_source.read_bytes(),
        )
        saved = json.loads(self.manifest.read_text(encoding='utf-8'))
        self.assertEqual(
            saved['source_schema'], 'oas/config/show/args_schema.json'
        )
        self.assertEqual(
            saved['source_data'], 'oas/config/show/args_data.json'
        )
        self.assertEqual(saved['task'], 'DemoTask')
        self.assertEqual(saved['oas_commit'], self.commit)
        self.assertEqual(
            saved['schema_bytes'], len(self.target_schema.read_bytes())
        )
        self.assertEqual(saved['data_bytes'], len(self.target_data.read_bytes()))
        self.assertEqual(saved['data_sha256'], manifest['data_sha256'])
        self.assertIn('schema_sha256', saved)
        self.assertIn('values_sha256', saved)

    def test_check_passes_after_sync(self):
        self._sync()

        saved = sync_args_fixture.check_fixture(
            self.oas_root,
            target_schema=self.target_schema,
            target_data=self.target_data,
            manifest=self.manifest,
        )

        self.assertEqual(saved['task'], 'DemoTask')

    def test_check_fails_when_the_committed_fixture_changes(self):
        self._sync()
        changed = fixture_payload()
        changed['values']['DemoTask']['group']['count'] = 2
        self._write_fixture(changed, 'b' * 40)

        with self.assertRaisesRegex(ValueError, 'differs from the OAS'):
            sync_args_fixture.check_fixture(
                self.oas_root,
                target_schema=self.target_schema,
                target_data=self.target_data,
                manifest=self.manifest,
            )

    def test_check_fails_when_the_manifest_hash_changes(self):
        self._sync()
        manifest = json.loads(self.manifest.read_text(encoding='utf-8'))
        manifest['data_sha256'] = '0' * 64
        self.manifest.write_text(json.dumps(manifest), encoding='utf-8')

        with self.assertRaisesRegex(ValueError, 'data_sha256'):
            sync_args_fixture.check_fixture(
                self.oas_root,
                target_schema=self.target_schema,
                target_data=self.target_data,
                manifest=self.manifest,
            )

    def test_sync_fails_when_values_do_not_match_the_schema(self):
        invalid = fixture_payload()
        del invalid['values']['DemoTask']['group']['count']
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'has no fixture value'):
            self._sync()

    def test_sync_fails_for_unknown_value_groups(self):
        invalid = fixture_payload()
        invalid['values']['DemoTask']['other'] = {'x': 1}
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'is not in the schema'):
            self._sync()

    def test_sync_accepts_dynamic_group_addresses(self):
        self._sync()

        self.assertTrue(self.target_schema.is_file())
        self.assertTrue(self.target_data.is_file())

    def test_sync_fails_when_dynamic_group_uses_the_base_name(self):
        invalid = fixture_payload()
        values = invalid['values']['DemoTask']
        values['targets'] = values.pop('targets@0')
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'field@index'):
            self._sync()

    def test_sync_fails_when_a_dynamic_index_is_invalid(self):
        invalid = fixture_payload()
        values = invalid['values']['DemoTask']
        values['targets@bad'] = values.pop('targets@0')
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'invalid index'):
            self._sync()

    def test_sync_fails_when_a_dynamic_group_has_no_instances(self):
        invalid = fixture_payload()
        del invalid['values']['DemoTask']['targets@0']
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'has no fixture instances'):
            self._sync()

    def test_sync_fails_when_a_static_group_uses_an_address(self):
        invalid = fixture_payload()
        values = invalid['values']['DemoTask']
        values['group@0'] = values.pop('group')
        self._write_fixture(invalid, 'a' * 40)

        with self.assertRaisesRegex(ValueError, 'not a dynamic group'):
            self._sync()

    def test_check_fails_when_the_manifest_is_missing(self):
        self._sync()
        self.manifest.unlink()

        with self.assertRaisesRegex(ValueError, 'manifest is missing'):
            sync_args_fixture.check_fixture(
                self.oas_root,
                target_schema=self.target_schema,
                target_data=self.target_data,
                manifest=self.manifest,
            )


if __name__ == '__main__':
    unittest.main()
