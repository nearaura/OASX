import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/source/line_info.dart';

import 'ignore_info.dart';

class StyleLintDiagnostic {
  StyleLintDiagnostic({
    required this.path,
    required this.line,
    required this.column,
    required this.severity,
    required this.code,
    required this.message,
  });

  final String path;
  final int line;
  final int column;
  final String severity;
  final String code;
  final String message;

  String format() => '$path:$line:$column - $severity - $code - $message';
}

class DiagnosticCollector implements DiagnosticListener {
  DiagnosticCollector({
    required this.path,
    required this.lineInfo,
    required this.ignoreInfo,
    this.severityOverride,
  });

  final String path;
  final LineInfo lineInfo;
  final IgnoreInfo ignoreInfo;
  final String? severityOverride;
  final List<StyleLintDiagnostic> diagnostics = [];

  @override
  void onDiagnostic(Diagnostic diagnostic) {
    final code = diagnostic.diagnosticCode.lowerCaseName;
    final location = lineInfo.getLocation(diagnostic.offset);
    if (ignoreInfo.isIgnored(code, location.lineNumber)) return;
    diagnostics.add(
      StyleLintDiagnostic(
        path: path,
        line: location.lineNumber,
        column: location.columnNumber,
        severity: severityOverride ?? _severityName(diagnostic.severity),
        code: code,
        message: diagnostic.message,
      ),
    );
  }

  static String _severityName(Severity severity) => switch (severity) {
    Severity.error => 'error',
    Severity.warning => 'warning',
    Severity.info => 'info',
  };
}
