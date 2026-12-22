import 'package:flutter_riverpod/flutter_riverpod.dart';

// OAS host updates need the OAS connection and Update topic, which this app does not have yet. 见 docs/release.md
enum OasUpdateAvailability { unavailable }

// The projection the OAS update page consumes; a future connection adapter fills it from the Update topic. 见 docs/release.md
final class OasUpdateProjection {
  const OasUpdateProjection({
    required this.instanceId,
    required this.availability,
    this.version,
    this.reason,
  });

  final String instanceId;
  final OasUpdateAvailability availability;
  final String? version;
  final String? reason;
}

abstract interface class OasUpdateSource {
  Future<OasUpdateProjection> read({
    required String hostId,
    required String instanceId,
  });
}

// Until a real OAS transport exists, every target reports an explicit unavailable state. 见 docs/release.md
final class UnavailableOasUpdateSource implements OasUpdateSource {
  const UnavailableOasUpdateSource();

  @override
  Future<OasUpdateProjection> read({
    required String hostId,
    required String instanceId,
  }) async => OasUpdateProjection(
    instanceId: instanceId,
    availability: OasUpdateAvailability.unavailable,
    reason: 'OAS transport is not available',
  );
}

final oasUpdateSourceProvider = Provider<OasUpdateSource>(
  (ref) => const UnavailableOasUpdateSource(),
);

final oasUpdateProvider = FutureProvider.family<OasUpdateProjection, String>(
  (ref, instanceId) => ref
      .watch(oasUpdateSourceProvider)
      .read(hostId: instanceId, instanceId: instanceId),
);
