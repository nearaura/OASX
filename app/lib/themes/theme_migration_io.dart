import 'dart:io';

import 'package:oasx/themes/theme_directories.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

// 把旧 `<support>/themes/` 里的用户主题搬到 BlobStore 根下的 `themes/`。同一文件系统内 `rename` 是原子的，所以只搬正式目录；`.staging-`、`.trash-`、`.old-` 这类中间态留给下一次目录级提交清理，不搬。 见 docs/openspec/changes/storage-architecture/design.md
Future<List<String>> migrateThemeFolders() async {
  final support = await getApplicationSupportDirectory();
  return migrateThemeFoldersBetween(
    Directory(path.join(support.path, 'themes')),
    await themePackagesDirectory(),
  );
}

// [from] 里每个 `user-*` 目录搬到 [to]；目标已存在或改名失败就留在原处 并计入返回值的 `skipped` 语义（这里只返回搬走的名字，调用方按差异对账）。 见 docs/openspec/changes/theme/design.md
Future<List<String>> migrateThemeFoldersBetween(
  Directory from,
  Directory to,
) async {
  if (!await from.exists()) return const [];
  final moved = <String>[];
  await for (final entity in from.list(followLinks: false)) {
    if (entity is! Directory) continue;
    final name = entity.uri.pathSegments.lastWhere((part) => part.isNotEmpty);
    if (!name.startsWith('user-')) continue;
    final destination = Directory(path.join(to.path, name));
    if (await destination.exists()) continue;
    try {
      await entity.rename(destination.path);
      moved.add(name);
    } on FileSystemException {
      // 搬不动就留在旧目录，不覆盖新位置已有的包。 见 docs/openspec/changes/theme/design.md
    }
  }
  return moved;
}
