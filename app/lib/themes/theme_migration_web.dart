/// Web 没有原生目录，主题包从第一次起就写在 BlobStore 里，没有旧目录要搬。
Future<List<String>> migrateThemeFolders() async => const [];
