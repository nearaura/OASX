import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/update/update_checker.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_source.dart';

import '../support/update_test_support.dart';

void main() {
  test('多个更新源取最高版本与最高构建', () async {
    final older = FakeUpdateSource(
      'mirror',
      release: testRelease(version: '1.2.0+10', sourceId: 'mirror'),
    );
    final newer = FakeUpdateSource(
      'github',
      release: testRelease(version: '1.2.0+20', sourceId: 'github'),
    );
    final result = await UpdateChecker([older, newer]).check(testTarget);

    expect(result.candidate?.version.toString(), '1.2.0+20');
    expect(result.candidate?.release.sourceId, 'github');
    expect(result.candidate?.assets.single.sourceId, 'github');
    expect(result.allFailed, isFalse);
  });

  test('同版本合并各源产物并按源优先级保留主来源', () async {
    final github = FakeUpdateSource(
      'github',
      release: testRelease(
        version: '1.2.0+20',
        sourceId: 'github',
        notes: 'GitHub 说明',
        assets: [testAsset(fileName: 'oasx_github.zip', sourceId: 'github')],
      ),
    );
    final mirror = FakeUpdateSource(
      'mirror',
      release: testRelease(
        version: '1.2.0+20',
        sourceId: 'mirror',
        notes: '镜像说明',
        assets: [
          testAsset(fileName: 'oasx_mirror.zip', sourceId: 'mirror'),
          testAsset(
            fileName: 'oasx_mirror_arm64.zip',
            sourceId: 'mirror',
            architecture: UpdateArchitecture.arm64,
          ),
        ],
      ),
    );
    final result = await UpdateChecker([github, mirror]).check(testTarget);

    expect(result.candidate?.release.sourceId, 'github');
    expect(result.candidate?.release.notes, 'GitHub 说明');
    expect(
      result.candidate?.assets.map((asset) => asset.url.toString()).toSet(),
      {
        'https://example.test/oasx_github.zip',
        'https://example.test/oasx_mirror.zip',
      },
    );
  });

  test('缺少当前平台、架构或渠道产物时返回无更新而不是跨平台回退', () async {
    final source = FakeUpdateSource(
      'github',
      release: testRelease(
        assets: [
          testAsset(
            fileName: 'oasx_android.apk',
            platform: UpdatePlatform.android,
            architecture: UpdateArchitecture.arm64,
          ),
          testAsset(fileName: 'oasx_beta.zip', channel: UpdateChannel.beta),
          testAsset(
            fileName: 'oasx_arm64.zip',
            architecture: UpdateArchitecture.arm64,
          ),
        ],
      ),
    );
    final result = await UpdateChecker([source]).check(testTarget);
    expect(result.candidate, isNull);
    expect(result.allFailed, isFalse);
  });

  test('单个源失败不影响其他源，全部失败才标记全失败', () async {
    final failed = FakeUpdateSource(
      'broken',
      error: const UpdateSourceException(
        UpdateSourceFailureKind.network,
        'offline',
      ),
    );
    final success = FakeUpdateSource(
      'github',
      release: testRelease(sourceId: 'github'),
    );
    final mixed = await UpdateChecker([failed, success]).check(testTarget);
    expect(mixed.candidate, isNotNull);
    expect(mixed.failures, hasLength(1));

    final allFailed = await UpdateChecker([failed]).check(testTarget);
    expect(allFailed.candidate, isNull);
    expect(allFailed.allFailed, isTrue);
  });

  test('源明确没有版本时不算失败', () async {
    final empty = FakeUpdateSource('mirror');
    final result = await UpdateChecker([empty]).check(testTarget);
    expect(result.candidate, isNull);
    expect(result.allFailed, isFalse);
  });
}
