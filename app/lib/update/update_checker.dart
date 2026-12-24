import 'dart:async';

import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_source.dart';

final class UpdateSourceFailure {
  const UpdateSourceFailure({
    required this.sourceId,
    required this.kind,
    required this.message,
  });

  final String sourceId;
  final UpdateSourceFailureKind kind;
  final String message;
}

final class UpdateCheckResult {
  const UpdateCheckResult({
    required this.candidate,
    required this.failures,
    required this.successfulSources,
  });

  final UpdateCandidate? candidate;
  final List<UpdateSourceFailure> failures;
  final int successfulSources;

  bool get allFailed => successfulSources == 0;
}

// Reads sources for a target and orders equal-version artifacts by source priority. 见 docs/release.md
final class UpdateChecker {
  const UpdateChecker(this.sources);

  final List<AppUpdateSource> sources;

  Future<UpdateCheckResult> check(UpdateTarget target) async {
    final results = await Future.wait(
      sources.map((source) async {
        try {
          final release = await source.fetch(target);
          return _SourceResult(source.id, release);
        } on UpdateSourceException catch (error) {
          return _SourceResult.failed(
            source.id,
            UpdateSourceFailure(
              sourceId: source.id,
              kind: error.kind,
              message: error.message,
            ),
          );
        } on Object catch (error) {
          return _SourceResult.failed(
            source.id,
            UpdateSourceFailure(
              sourceId: source.id,
              kind: UpdateSourceFailureKind.network,
              message: error.toString(),
            ),
          );
        }
      }),
    );

    final successful = results.where((result) => !result.failed).toList();
    final failures = [
      for (final result in results)
        if (result.failure case final failure?) failure,
    ];
    final usable = successful
        .where((result) => result.release != null)
        .toList();
    if (usable.isEmpty) {
      return UpdateCheckResult(
        candidate: null,
        failures: failures,
        successfulSources: successful.length,
      );
    }
    usable.sort((a, b) {
      final version = b.release!.release.version.compareTo(
        a.release!.release.version,
      );
      if (version != 0) return version;
      return sources
          .indexWhere((source) => source.id == a.sourceId)
          .compareTo(sources.indexWhere((source) => source.id == b.sourceId));
    });
    final best = usable.first.release!;
    final assets = <UpdateAsset>[];
    final seenUrls = <String>{};
    for (final result in usable) {
      final release = result.release!;
      if (release.release.version != best.release.version) continue;
      for (final asset in release.assets) {
        if (!target.matches(asset) || !asset.isComplete) continue;
        if (seenUrls.add(asset.url.toString())) assets.add(asset);
      }
    }
    if (assets.isEmpty) {
      return UpdateCheckResult(
        candidate: null,
        failures: failures,
        successfulSources: successful.length,
      );
    }
    return UpdateCheckResult(
      candidate: UpdateCandidate(
        release: UpdateRelease(
          version: best.release.version,
          notes: best.release.notes,
          publishedAt: best.release.publishedAt,
          releasePage: best.release.releasePage,
          sourceId: best.release.sourceId,
        ),
        assets: assets,
      ),
      failures: failures,
      successfulSources: successful.length,
    );
  }
}

final class _SourceResult {
  const _SourceResult(this.sourceId, this.release) : failure = null;

  const _SourceResult.failed(this.sourceId, UpdateSourceFailure this.failure)
    : release = null;

  final String sourceId;
  final UpdateSourceRelease? release;
  final UpdateSourceFailure? failure;

  bool get failed => failure != null;
}
