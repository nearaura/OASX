"""Copy the OAS args fixtures into OASX and verify their provenance.

The OAS generator is ``oas/config/show/args_fixture.py``.  OASX consumes its
committed ``args_schema.json`` and ``args_data.json``; this tool never imports
the OAS Python models.

Usage (from the OASX repository root)::

    uv run --locked python app/tool/sync_args_fixture.py \
        --oas-root ../solana/OnmyojiAutoScript

    uv run --locked python app/tool/sync_args_fixture.py --check \
        --oas-root ../solana/OnmyojiAutoScript
"""

from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path
from typing import Any

SCHEMA_SOURCE_RELATIVE = Path('oas/config/show/args_schema.json')
DATA_SOURCE_RELATIVE = Path('oas/config/show/args_data.json')
TARGET_SCHEMA = (
    Path(__file__).resolve().parents[1]
    / 'assets'
    / 'fixtures'
    / 'args'
    / 'solana'
    / 'args_schema.json'
)
TARGET_DATA = TARGET_SCHEMA.with_name('args_data.json')
MANIFEST = TARGET_SCHEMA.with_name('args_fixture.manifest.json')
REQUIRED_FIXTURE_KEYS = {'version', 'task', 'schema', 'values'}


def _canonical_bytes(value: Any) -> bytes:
    return json.dumps(
        value,
        ensure_ascii=False,
        sort_keys=True,
        separators=(',', ':'),
    ).encode('utf-8')


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _resolve_group(node: dict[str, Any], definitions: dict[str, Any]) -> dict[str, Any]:
    ref = node.get('$ref')
    if not ref:
        return node
    return definitions[ref.rsplit('/', 1)[-1]]


def _split_group_address(group_name: str) -> tuple[str, int | None]:
    base, separator, raw_index = group_name.partition('@')
    if not separator:
        return group_name, None
    if not raw_index.isdigit():
        raise ValueError(f'value group {group_name!r} has an invalid index')
    return base, int(raw_index)


def combine_fixture(schema: Any, data: Any) -> dict[str, Any]:
    """Combine the OAS schema and data files into one validation payload."""
    if not isinstance(schema, dict):
        raise ValueError('args schema must be a JSON object')
    if not isinstance(data, dict):
        raise ValueError('args data must be a JSON object')
    return {**data, 'schema': schema}


def validate_fixture(payload: Any) -> None:
    """Check that fixture values match the task schema's groups and fields."""
    if not isinstance(payload, dict):
        raise ValueError('args fixture must be a JSON object')
    missing = REQUIRED_FIXTURE_KEYS - set(payload)
    if missing:
        raise ValueError(f'args fixture is missing keys: {sorted(missing)}')
    if payload['version'] != 1:
        raise ValueError(f"unsupported args fixture version: {payload['version']!r}")

    task = payload['task']
    schema = payload['schema']
    values = payload['values']
    if not isinstance(task, str) or not task:
        raise ValueError('args fixture task must be a non-empty string')
    if not isinstance(schema, dict):
        raise ValueError('args fixture schema must be an object')
    if not isinstance(values, dict) or task not in values:
        raise ValueError(f'args fixture values must contain task {task!r}')

    definitions = schema.get('$defs', {})
    task_groups = schema.get('properties')
    value_groups = values[task]
    if not isinstance(task_groups, dict) or not isinstance(value_groups, dict):
        raise ValueError('task schema and values must contain groups')

    dynamic_indices: dict[str, set[int]] = {}
    for group_name, group_value in value_groups.items():
        base_name, index = _split_group_address(group_name)
        if base_name not in task_groups:
            raise ValueError(f'value group {group_name!r} is not in the schema')
        if not isinstance(group_value, dict):
            raise ValueError(f'value group {group_name!r} must be an object')
        group_schema = _resolve_group(task_groups[base_name], definitions)
        is_array = group_schema.get('type') == 'array'
        if index is None:
            if is_array:
                raise ValueError(
                    f'value group {group_name!r} must use field@index addressing'
                )
        else:
            if not is_array:
                raise ValueError(
                    f'value group {group_name!r} is not a dynamic group'
                )
            dynamic_indices.setdefault(base_name, set()).add(index)
            group_schema = _resolve_group(
                group_schema.get('items', {}),
                definitions,
            )
        fields = group_schema.get('properties', {})
        if not isinstance(fields, dict):
            raise ValueError(f'schema group {group_name!r} has no fields')
        for field_name in group_value:
            if field_name not in fields:
                raise ValueError(
                    f'value {group_name}.{field_name} is not in the schema'
                )
        for field_name in fields:
            if field_name not in group_value:
                raise ValueError(
                    f'schema field {group_name}.{field_name} has no fixture value'
                )

    for group_name in task_groups:
        group_schema = _resolve_group(task_groups[group_name], definitions)
        if group_schema.get('type') == 'array':
            if not dynamic_indices.get(group_name):
                raise ValueError(
                    f'schema dynamic group {group_name!r} has no fixture instances'
                )
        elif group_name not in value_groups:
            raise ValueError(f'schema group {group_name!r} has no fixture values')


def _git_head(oas_root: Path) -> str:
    try:
        result = subprocess.run(
            ['git', '-C', str(oas_root), 'rev-parse', 'HEAD'],
            capture_output=True,
            text=True,
            check=True,
        )
    except (OSError, subprocess.CalledProcessError) as exc:
        raise ValueError(f'cannot read OAS git commit from {oas_root}') from exc
    commit = result.stdout.strip()
    if not commit:
        raise ValueError(f'cannot read OAS git commit from {oas_root}')
    return commit


def _manifest(
    schema_bytes: bytes,
    data_bytes: bytes,
    payload: dict[str, Any],
    oas_commit: str,
) -> dict[str, Any]:
    return {
        'source_schema': SCHEMA_SOURCE_RELATIVE.as_posix(),
        'source_data': DATA_SOURCE_RELATIVE.as_posix(),
        'task': payload['task'],
        'oas_commit': oas_commit,
        'schema_sha256': _sha256(schema_bytes),
        'data_sha256': _sha256(data_bytes),
        'values_sha256': _sha256(_canonical_bytes(payload['values'])),
        'schema_bytes': len(schema_bytes),
        'data_bytes': len(data_bytes),
    }


def _write_json(path: Path, payload: dict[str, Any]) -> None:
    path.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )


def _read_sources(
    oas_root: Path,
) -> tuple[bytes, bytes, dict[str, Any]]:
    schema_bytes = (oas_root / SCHEMA_SOURCE_RELATIVE).read_bytes()
    data_bytes = (oas_root / DATA_SOURCE_RELATIVE).read_bytes()
    payload = combine_fixture(
        json.loads(schema_bytes.decode('utf-8')),
        json.loads(data_bytes.decode('utf-8')),
    )
    validate_fixture(payload)
    return schema_bytes, data_bytes, payload


def sync_fixture(
    oas_root: Path,
    *,
    target_schema: Path = TARGET_SCHEMA,
    target_data: Path = TARGET_DATA,
    manifest: Path = MANIFEST,
    oas_commit: str | None = None,
) -> dict[str, Any]:
    """Copy the OAS committed fixtures and write their provenance manifest."""
    schema_bytes, data_bytes, payload = _read_sources(oas_root)
    commit = oas_commit or _git_head(oas_root)

    target_schema.parent.mkdir(parents=True, exist_ok=True)
    target_data.parent.mkdir(parents=True, exist_ok=True)
    target_schema.write_bytes(schema_bytes)
    target_data.write_bytes(data_bytes)
    manifest_payload = _manifest(schema_bytes, data_bytes, payload, commit)
    _write_json(manifest, manifest_payload)
    return manifest_payload


def check_fixture(
    oas_root: Path,
    *,
    target_schema: Path = TARGET_SCHEMA,
    target_data: Path = TARGET_DATA,
    manifest: Path = MANIFEST,
) -> dict[str, Any]:
    """Verify that OASX's copied fixtures and manifest match the OAS source."""
    schema_bytes, data_bytes, payload = _read_sources(oas_root)
    for target, expected_bytes, label in (
        (target_schema, schema_bytes, 'schema'),
        (target_data, data_bytes, 'data'),
    ):
        if not target.is_file():
            raise ValueError(f'fixture {label} is missing: {target}')
        if target.read_bytes() != expected_bytes:
            raise ValueError(
                f'OASX args fixture {label} differs from the OAS committed '
                'fixture; run sync_args_fixture.py'
            )
    if not manifest.is_file():
        raise ValueError(f'fixture manifest is missing: {manifest}')

    manifest_payload = json.loads(manifest.read_text(encoding='utf-8'))
    if not manifest_payload.get('oas_commit'):
        raise ValueError('fixture manifest is missing oas_commit')
    expected = _manifest(
        schema_bytes,
        data_bytes,
        payload,
        str(manifest_payload['oas_commit']),
    )
    for key, value in expected.items():
        if key == 'oas_commit':
            continue
        if manifest_payload.get(key) != value:
            raise ValueError(f'fixture manifest field {key!r} does not match')
    return manifest_payload


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description='Copy and verify the OAS args fixtures.',
    )
    parser.add_argument(
        '--oas-root',
        type=Path,
        required=True,
        help='Path to the OnmyojiAutoScript (OAS) checkout.',
    )
    parser.add_argument(
        '--check',
        action='store_true',
        help='Only verify; do not write files.',
    )
    args = parser.parse_args(argv)

    try:
        if args.check:
            manifest = check_fixture(args.oas_root)
            print(
                'args fixtures are in sync: '
                f'{TARGET_SCHEMA}, {TARGET_DATA} '
                f'(OAS {manifest["oas_commit"]})'
            )
        else:
            manifest = sync_fixture(args.oas_root)
            print(
                'args fixtures synced: '
                f'{TARGET_SCHEMA}, {TARGET_DATA} '
                f'(OAS {manifest["oas_commit"]})'
            )
    except (OSError, ValueError) as exc:
        print(f'args fixture check failed: {exc}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
