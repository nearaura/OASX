import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_editor_page.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';

abstract class _TestBlobs implements BlobStore {
  @override
  Future<List<BlobEntry>> list(String dir) async => throw UnimplementedError();

  @override
  Future<void> writeAtomic(String path, Uint8List bytes) async =>
      throw UnimplementedError();

  @override
  Future<void> writeFolder(String dir, Map<String, Uint8List> files) async =>
      throw UnimplementedError();

  @override
  Future<void> delete(String path) async => throw UnimplementedError();

  @override
  Future<({int used, int? quota})> usage() async => throw UnimplementedError();
}

final class _PendingBlobs extends _TestBlobs {
  final _read = Completer<Uint8List>();

  @override
  Future<Uint8List> read(String path) => _read.future;
}

final class _BytesBlobs extends _TestBlobs {
  _BytesBlobs(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List> read(String path) async => bytes;
}

const _wallpaper = CustomWallpaper(
  path: 'wallpaper/a.png',
  width: 32,
  height: 24,
);

Future<void> _pumpEditor(WidgetTester tester, BlobStore blobs) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [blobStoreProvider.overrideWithValue(blobs)],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const WallpaperEditorPage(wallpaper: _wallpaper),
      ),
    ),
  );
}

void main() {
  testWidgets('壁纸调整页在图片读完前显示进度，不因取景崩溃', (tester) async {
    await _pumpEditor(tester, _PendingBlobs());
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('wallpaper-editor-view')), findsNothing);
  });

  testWidgets('壁纸调整页读完图后显示可调整的取景', (tester) async {
    final image = await tester.runAsync(
      () => createTestImage(width: 32, height: 24),
    );
    final png = await tester.runAsync(
      () => image!.toByteData(format: ui.ImageByteFormat.png),
    );
    image!.dispose();
    await _pumpEditor(tester, _BytesBlobs(png!.buffer.asUint8List()));

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('wallpaper-editor-view')), findsOneWidget);
  });
}
