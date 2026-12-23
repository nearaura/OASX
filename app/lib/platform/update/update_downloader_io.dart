import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:path/path.dart' as p;

UpdateDownloader createPlatformUpdateDownloader() => const IoUpdateDownloader();

final class IoUpdateDownloader implements UpdateDownloader {
  const IoUpdateDownloader();

  @override
  Future<DownloadedUpdate> download({
    required List<UpdateAsset> assets,
    required String directory,
    required UpdateSignatureVerifier verifier,
    required UpdateCancelToken cancelToken,
    required void Function(UpdateDownloadProgress progress) onProgress,
  }) async {
    if (assets.isEmpty) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.invalidFile,
        'No update artifact matches this platform.',
      );
    }
    await Directory(directory).create(recursive: true);
    final client = HttpClient()..autoUncompress = false;
    UpdateDownloadException? lastFailure;
    try {
      for (final asset in assets) {
        _checkCancelled(cancelToken);
        final path = p.join(directory, _safeFileName(asset.fileName));
        final file = File(path);
        final part = File('$path.part');
        try {
          final existing = await _matches(file, asset, verifier, cancelToken);
          if (existing) {
            onProgress(
              UpdateDownloadProgress(
                stage: UpdateDownloadStage.verifying,
                received: asset.size,
                total: asset.size,
                sourceId: asset.sourceId,
              ),
            );
            return DownloadedUpdate(asset, path, asset.sha256);
          }
          if (await file.exists()) await file.delete();
          await _downloadAsset(client, asset, part, cancelToken, onProgress);
          onProgress(
            UpdateDownloadProgress(
              stage: UpdateDownloadStage.verifying,
              received: asset.size,
              total: asset.size,
              sourceId: asset.sourceId,
            ),
          );
          await _verify(part, asset, verifier, cancelToken);
          if (await file.exists()) await file.delete();
          await part.rename(path);
          return DownloadedUpdate(asset, path, asset.sha256);
        } on UpdateDownloadCancelled {
          rethrow;
        } on UpdateDownloadException catch (error) {
          lastFailure = error;
          if (error.kind != UpdateDownloadFailureKind.network) {
            await _delete(part);
            await _delete(file);
          }
        } on Object catch (error) {
          lastFailure = UpdateDownloadException(
            UpdateDownloadFailureKind.network,
            'The update download failed.',
            error,
          );
        }
      }
    } finally {
      client.close(force: true);
    }
    throw lastFailure ??
        const UpdateDownloadException(
          UpdateDownloadFailureKind.network,
          'No update source could deliver the artifact.',
        );
  }

  Future<void> _downloadAsset(
    HttpClient client,
    UpdateAsset asset,
    File part,
    UpdateCancelToken cancelToken,
    void Function(UpdateDownloadProgress progress) onProgress,
  ) async {
    var received = await part.exists() ? await part.length() : 0;
    if (received > asset.size) {
      await _delete(part);
      received = 0;
    }
    final request = await client.getUrl(asset.url);
    request.followRedirects = true;
    for (final entry in asset.headers.entries) {
      request.headers.set(entry.key, entry.value);
    }
    if (received > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$received-');
    }
    final response = await request.close().timeout(const Duration(seconds: 30));
    final append = switch (response.statusCode) {
      HttpStatus.partialContent when received > 0 => _checkPartial(
        response,
        received,
      ),
      HttpStatus.ok => false,
      HttpStatus.requestedRangeNotSatisfiable => _handleSatisfiedRange(
        part,
        asset,
      ),
      _ => throw UpdateDownloadException(
        UpdateDownloadFailureKind.network,
        'The update source returned HTTP ${response.statusCode}.',
      ),
    };
    if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
      return;
    }
    final sink = part.openWrite(
      mode: append ? FileMode.append : FileMode.write,
    );
    var current = append ? received : 0;
    try {
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        _checkCancelled(cancelToken);
        sink.add(chunk);
        current += chunk.length;
        if (current > asset.size) {
          throw const UpdateDownloadException(
            UpdateDownloadFailureKind.sizeMismatch,
            'The update artifact is larger than its manifest says.',
          );
        }
        onProgress(
          UpdateDownloadProgress(
            stage: UpdateDownloadStage.downloading,
            received: current,
            total: asset.size,
            sourceId: asset.sourceId,
          ),
        );
      }
    } finally {
      await sink.close();
    }
    if (current != asset.size) {
      throw UpdateDownloadException(
        UpdateDownloadFailureKind.network,
        'The update download stopped at $current of ${asset.size} bytes.',
      );
    }
  }

  bool _checkPartial(HttpClientResponse response, int expectedStart) {
    final value = response.headers.value(HttpHeaders.contentRangeHeader);
    if (value == null) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.network,
        'The update source did not say which byte range it resumed.',
      );
    }
    final start = RegExp(r'^bytes (\d+)-').firstMatch(value);
    if (start == null || int.parse(start.group(1)!) != expectedStart) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.network,
        'The update source resumed at the wrong byte.',
      );
    }
    return true;
  }

  bool _handleSatisfiedRange(File part, UpdateAsset asset) {
    if (part.existsSync() && part.lengthSync() == asset.size) return true;
    throw const UpdateDownloadException(
      UpdateDownloadFailureKind.network,
      'The update source rejected the resume range.',
    );
  }

  Future<bool> _matches(
    File file,
    UpdateAsset asset,
    UpdateSignatureVerifier verifier,
    UpdateCancelToken cancelToken,
  ) async {
    if (!await file.exists()) return false;
    if (await file.length() != asset.size) return false;
    try {
      await _verify(file, asset, verifier, cancelToken);
      return true;
    } on UpdateDownloadCancelled {
      rethrow;
    } on UpdateDownloadException {
      return false;
    }
  }

  Future<void> _verify(
    File file,
    UpdateAsset asset,
    UpdateSignatureVerifier verifier,
    UpdateCancelToken cancelToken,
  ) async {
    _checkCancelled(cancelToken);
    if (!await file.exists()) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.invalidFile,
        'The update artifact is missing.',
      );
    }
    if (await file.length() != asset.size) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.sizeMismatch,
        'The update artifact size does not match its manifest.',
      );
    }
    final digest = await _sha256(file, cancelToken);
    if (digest != asset.sha256.toLowerCase()) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.hashMismatch,
        'The update artifact SHA-256 does not match its manifest.',
      );
    }
    _checkCancelled(cancelToken);
    final bytes = await file.readAsBytes();
    _checkCancelled(cancelToken);
    if (!await verifier.verify(bytes, asset.signature)) {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.signatureMismatch,
        'The update artifact signature does not match the release key.',
      );
    }
  }

  Future<String> _sha256(File file, UpdateCancelToken cancelToken) async {
    final digestSink = _DigestSink();
    final sink = sha256.startChunkedConversion(digestSink);
    try {
      await for (final chunk in file.openRead()) {
        _checkCancelled(cancelToken);
        sink.add(chunk);
      }
    } finally {
      sink.close();
    }
    return digestSink.value.toString();
  }

  void _checkCancelled(UpdateCancelToken cancelToken) {
    if (cancelToken.isCancelled) throw const UpdateDownloadCancelled();
  }

  String _safeFileName(String fileName) {
    final name = p
        .basename(fileName)
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (name.isEmpty || name == '.' || name == '..') {
      throw const UpdateDownloadException(
        UpdateDownloadFailureKind.invalidFile,
        'The update artifact has an unsafe file name.',
      );
    }
    return name;
  }

  Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The next attempt verifies and overwrites a leftover file. 见 docs/release.md
    }
  }
}

final class _DigestSink implements Sink<Digest> {
  Digest? _value;

  @override
  void add(Digest value) {
    _value = value;
  }

  @override
  void close() {}

  Digest get value => _value!;
}
