/// Parses `// ignore:` and `// ignore_for_file:` comments from source code.
class IgnoreInfo {
  IgnoreInfo._(this._fileIgnores, this._lineIgnores);

  final Set<String> _fileIgnores;
  final Map<int, Set<String>> _lineIgnores;

  factory IgnoreInfo.parse(String source) {
    final fileIgnores = <String>{};
    final lineIgnores = <int, Set<String>>{};
    final lines = source.split('\n');

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final lineNumber = i + 1;

      final fileMatch = _ignoreForFilePattern.firstMatch(line);
      if (fileMatch != null) {
        fileIgnores.addAll(_parseCodes(fileMatch.group(1)!));
        continue;
      }

      final lineMatch = _ignorePattern.firstMatch(line);
      if (lineMatch != null) {
        (lineIgnores[lineNumber + 1] ??= {}).addAll(
          _parseCodes(lineMatch.group(1)!),
        );
        continue;
      }

      final inlineMatch = _inlineIgnorePattern.firstMatch(line);
      if (inlineMatch != null) {
        (lineIgnores[lineNumber] ??= {}).addAll(
          _parseCodes(inlineMatch.group(1)!),
        );
      }
    }

    return IgnoreInfo._(fileIgnores, lineIgnores);
  }

  /// Returns true if [code] should be ignored at [line] (1-based).
  bool isIgnored(String code, int line) {
    if (_fileIgnores.contains(code)) return true;
    return _lineIgnores[line]?.contains(code) ?? false;
  }

  static List<String> _parseCodes(String raw) {
    return raw
        .split(',')
        .map((s) => s.trim())
        .map((s) => s.contains('/') ? s.split('/').last : s)
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static final _ignoreForFilePattern = RegExp(
    r'^//\s*ignore_for_file:\s*(.+)$',
  );
  static final _ignorePattern = RegExp(r'^//\s*ignore:\s*(.+)$');
  static final _inlineIgnorePattern = RegExp(r'\S.*//\s*ignore:\s*(.+)$');
}
