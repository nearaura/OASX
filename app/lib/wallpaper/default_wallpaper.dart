// 随包默认图：首次点选「自定义」时按普通导入写入 BlobStore 的 `wallpaper/`， 之后作为一条常规模 CustomWallpaper 使用。资源在 `app/assets/images/`。 见 docs/openspec/changes/add-wallpaper-background/design.md
import 'package:oasx/wallpaper/custom_wallpaper.dart';

// 随包默认图的资源路径。 见 docs/openspec/changes/add-wallpaper-background/design.md
const defaultWallpaperAsset = 'assets/images/default-background.jpg';

// 随包默认图的初始观感：这张图是 650×365，不模糊、浅色不盖页面色、深色压暗 0.2。 见 docs/openspec/changes/add-wallpaper-background/design.md
const defaultWallpaper = CustomWallpaper(
  path: defaultWallpaperAsset,
  width: 650,
  height: 365,
  blur: 0,
  lighten: 0,
  dim: 0.2,
);
