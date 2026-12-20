import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:oasx/store/store.dart';
import 'package:web/web.dart' as web;

@JS('oasxProbe')
external set _probe(JSFunction? function);

// 临时探针：在浏览器里跑一遍 WebBlobStore，结果写进页面。 见 docs/openspec/changes/performance-measurement/design.md
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _probe = (() async {
    final store = createBlobStore();
    final report = <String>[];
    try {
      final root = await web.window.navigator.storage.getDirectory().toDart;
      final move = (root as JSObject).getProperty<JSAny?>('move'.toJS);
      report.add('folderCommit=${move is JSFunction}');

      await store.writeAtomic(
        'themes/a/x.bin',
        Uint8List.fromList([1, 2, 3, 4]),
      );
      report.add('pick=ok');
      await store.writeAtomic('themes/a/y.bin', Uint8List.fromList([5]));
      report.add('read=${await store.read('themes/a/x.bin')}');
      final listed = await store.list('themes');
      report.add('list=${listed.map((e) => '${e.path}:${e.size}').join(',')}');
      try {
        await store.read('themes/none.bin');
        report.add('missing=NOT_THROWN');
      } on BlobMissing {
        report.add('missing=BlobMissing');
      }
      try {
        await store.writeAtomic('../escape', Uint8List(1));
        report.add('badpath=NOT_THROWN');
        // ignore: avoid_catching_errors
      } on ArgumentError {
        report.add('badpath=ArgumentError');
      }

      // 目录级提交：先装一个包，再用新版本整体替换。 见 docs/openspec/changes/performance-measurement/design.md
      await store.writeFolder('packages/user-a', {
        'theme.json': Uint8List.fromList([1, 1]),
        'assets/logo.png': Uint8List.fromList([2, 2, 2]),
      });
      report.add(
        'folderRead=${await store.read('packages/user-a/theme.json')}',
      );
      report.add(
        'folderList=${(await store.list('packages/user-a')).map((e) => '${e.path}:${e.size}').join(',')}',
      );
      await store.writeFolder('packages/user-a', {
        'theme.json': Uint8List.fromList([9]),
      });
      report.add(
        'replacedList=${(await store.list('packages/user-a')).map((e) => e.path).join(',')}',
      );
      try {
        await store.read('packages/user-a/assets/logo.png');
        report.add('staleAsset=NOT_THROWN');
      } on BlobMissing {
        report.add('staleAsset=BlobMissing');
      }
      await store.delete('packages/user-a');
      report.add(
        'folderAfterDelete=${(await store.list('packages/user-a')).length}',
      );

      final usage = await store.usage();
      report.add('usage=${usage.used}/${usage.quota}');
      await store.delete('themes/a');
      report.add('afterDelete=${(await store.list('themes')).length}');
    } on Object catch (error) {
      report.add('ERR=$error');
    }
    return report.join('|').toJS;
  }).toJS;
}
