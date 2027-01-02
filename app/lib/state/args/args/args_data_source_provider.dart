import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/args/args/args_data_source.dart';
import 'package:oasx/state/args/args/args_fake_data_source.dart';
import 'package:oasx/state/args/args/args_fixture_loader.dart';

final argsDataSourceProvider = Provider<ArgsDataSource>((ref) {
  return ArgsFakeDataSource.loader(loadBundledArgsFixture);
});
