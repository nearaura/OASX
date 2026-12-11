import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:oasx/store/blob_store/blob_store_io.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/store/structured_store/database.dart';
import 'package:oasx/store/structured_store/drift_store.dart';

({StructuredStore store, Future<void> Function() close})
openTestStructuredStore() {
  final database = OasxDatabase(NativeDatabase.memory());
  return (store: DriftStructuredStore(database), close: database.close);
}

BlobStore createTestBlobStore(Directory root) =>
    IoBlobStore(root: () async => root);

/// 见 `docs/architecture.md`「store/ 门面」。
List<Override> storageOverrides() {
  final database = openTestStructuredStore();
  final blobs = Directory.systemTemp.createTempSync('oasx-widget-blobs');
  return [
    structuredStoreProvider.overrideWith((ref) {
      ref.onDispose(database.close);
      ref.onDispose(() => blobs.deleteSync(recursive: true));
      return database.store;
    }),
    blobStoreProvider.overrideWithValue(createTestBlobStore(blobs)),
    credentialStoreProvider.overrideWithValue(_MemoryCredentialStore()),
  ];
}

final class _MemoryCredentialStore implements CredentialStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
