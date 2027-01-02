import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:oasx/state/args/args/args_schema.dart';

const argsSchemaAssetPath = 'assets/fixtures/args/solana/args_schema.json';
const argsDataAssetPath = 'assets/fixtures/args/solana/args_data.json';

Future<ArgsFixture> loadBundledArgsFixture() async {
  final schema = await _loadSource(argsSchemaAssetPath, 'schema');
  final data = await _loadSource(argsDataAssetPath, 'data');
  return parseArgsFixtureSources(schema, data);
}

ArgsFixture parseArgsFixtureSources(String schemaSource, String dataSource) {
  final schema = _decodeSource(schemaSource, 'schema');
  final data = _decodeSource(dataSource, 'data');
  if (schema is! Map<String, dynamic>) {
    throw const FormatException('args schema must be a JSON object');
  }
  if (data is! Map<String, dynamic>) {
    throw const FormatException('args data must be a JSON object');
  }
  return ArgsFixture.parse(jsonEncode({...data, 'schema': schema}));
}

Future<String> _loadSource(String path, String label) async {
  try {
    return await rootBundle.loadString(path);
  } catch (error) {
    throw FormatException('args $label failed to load: $error');
  }
}

Object? _decodeSource(String source, String label) {
  try {
    return jsonDecode(source);
  } on FormatException catch (error) {
    throw FormatException('args $label is not valid JSON: ${error.message}');
  }
}
