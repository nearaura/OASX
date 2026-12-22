// Version and build number comparison for OASX release metadata. 见 docs/release.md
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(
    this.major,
    this.minor,
    this.patch, {
    this.preRelease = const [],
    this.build,
  });

  final int major;
  final int minor;
  final int patch;

  // Dot-separated pre-release identifiers. 见 docs/release.md
  final List<String> preRelease;

  // Shared build number (Android versionCode, appcast build). 见 docs/release.md
  final int? build;

  static final _pattern = RegExp(
    r'^[vV]?(\d+)\.(\d+)(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+([0-9A-Za-z.-]+))?$',
  );

  static AppVersion? tryParse(String? input) {
    final match = _pattern.firstMatch(input?.trim() ?? '');
    if (match == null) return null;
    final pre = match.group(4);
    if (pre != null && pre.split('.').any((part) => part.isEmpty)) {
      return null;
    }
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3) ?? '0'),
      preRelease: pre == null ? const [] : pre.split('.'),
      build: int.tryParse(match.group(5) ?? ''),
    );
  }

  AppVersion withBuild(int? build) =>
      AppVersion(major, minor, patch, preRelease: preRelease, build: build);

  bool get isPreRelease => preRelease.isNotEmpty;

  // Name without the build number, as release names and file names use it. 见 docs/release.md
  String get name =>
      '$major.$minor.$patch${isPreRelease ? '-${preRelease.join('.')}' : ''}';

  @override
  int compareTo(AppVersion other) {
    for (final (a, b) in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
    ]) {
      if (a != b) return a.compareTo(b);
    }
    final pre = _comparePreRelease(preRelease, other.preRelease);
    if (pre != 0) return pre;
    return (build ?? 0).compareTo(other.build ?? 0);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  static int _comparePreRelease(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) {
      return a.isEmpty == b.isEmpty ? 0 : (a.isEmpty ? 1 : -1);
    }
    for (var i = 0; i < a.length && i < b.length; i++) {
      final x = int.tryParse(a[i]);
      final y = int.tryParse(b[i]);
      final c = switch ((x, y)) {
        (final x?, final y?) => x.compareTo(y),
        (_?, null) => -1,
        (null, _?) => 1,
        (null, null) => a[i].compareTo(b[i]),
      };
      if (c != 0) return c;
    }
    return a.length.compareTo(b.length);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(name, build ?? 0);

  @override
  String toString() => build == null ? name : '$name+$build';
}
