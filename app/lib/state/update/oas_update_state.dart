import 'package:flutter_riverpod/flutter_riverpod.dart';

// OAS updates need the OAS connection and Update topic, which this app does not have yet. 见 docs/release.md
enum OasUpdateAvailability { unavailable }

// The projection the OAS update page consumes; a future connection adapter fills it from the Update topic. 见 docs/release.md
final class OasUpdateProjection {
  const OasUpdateProjection({
    required this.availability,
    this.version,
    this.reason,
  });

  final OasUpdateAvailability availability;
  final String? version;
  final String? reason;
}

abstract interface class OasUpdateSource {
  Future<OasUpdateProjection> read();
}

// Until a real OAS transport exists, the single OAS server reports an explicit unavailable state. 见 docs/release.md
final class UnavailableOasUpdateSource implements OasUpdateSource {
  const UnavailableOasUpdateSource();

  @override
  Future<OasUpdateProjection> read() async => const OasUpdateProjection(
    availability: OasUpdateAvailability.unavailable,
    reason: 'OAS transport is not available',
  );
}

final oasUpdateSourceProvider = Provider<OasUpdateSource>(
  (ref) => const UnavailableOasUpdateSource(),
);

final oasUpdateProvider = FutureProvider<OasUpdateProjection>(
  (ref) => ref.watch(oasUpdateSourceProvider).read(),
);
