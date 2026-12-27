// What leaves the phone in a diagnostics bundle: every line is masked by `redactDiagnostics` (launch tokens as the engine log masks them, API-key shapes, Bearer credentials, secret-named assignments). 见 docs/openspec/changes/logging-diagnostics/design.md

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/logs/log_redaction.dart';

const _sk = 'sk-4c1f0e7b9a2d4e6f8a1b3c5d7e9fa3f9';
final _ghp = 'ghp_${'aB3' * 12}';

void main() {
  test('a very long line is cut before it is scanned', () {
    final line = 'data:image/png;base64,${'A' * 10000}';
    final out = redactDiagnostics(line);
    expect(out.length, maxLineLength + 1);
    expect(out, endsWith('…'));
  });

  test('redactLines masks each line', () {
    expect(redactLines(['a token=x1', 'b']), ['a token=•••', 'b']);
  });

  test('redactJson masks strings only; keys and other values stay', () {
    expect(
      redactJson({
        'hasApiKey': true,
        'strikes': 2,
        'error': 'login failed for token=abc',
        'recent': ['dsh-x', 'url https://u:pw12345@h/'],
        'nested': {'note': null},
      }),
      {
        'hasApiKey': true,
        'strikes': 2,
        'error': 'login failed for token=•••',
        'recent': ['dsh-x', 'url https://u:•••@h/'],
        'nested': {'note': null},
      },
    );
  });
}
