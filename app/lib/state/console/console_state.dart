import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/console/console_instance.dart';
import 'package:oasx/state/console/console_mock.dart';

class ConsoleSummary {
  const ConsoleSummary({required this.total, required this.connected});

  final int total;
  final int connected;

  int get disconnected => total - connected;
}

final consoleInstancesProvider = Provider<List<ConsoleInstance>>(
  (ref) => consoleMockInstances,
);

final consoleSummaryProvider = Provider<ConsoleSummary>((ref) {
  final instances = ref.watch(consoleInstancesProvider);
  final connected = instances.where((instance) => instance.connected).length;
  return ConsoleSummary(total: instances.length, connected: connected);
});
