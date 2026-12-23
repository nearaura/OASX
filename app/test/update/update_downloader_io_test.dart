import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/update/update_downloader_io.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory directory;
  late List<String?> ranges;
  late List<String?> authorizations;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('oasx_update_download');
    ranges = [];
    authorizations = [];
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<HttpServer> serve(List<int> body) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      ranges.add(request.headers.value(HttpHeaders.rangeHeader));
      authorizations.add(
        request.headers.value(HttpHeaders.authorizationHeader),
      );
      final range = request.headers.value(HttpHeaders.rangeHeader);
      if (range != null) {
        final start = int.parse(
          RegExp(r'^bytes=(\d+)-').firstMatch(range)!.group(1)!,
        );
        final tail = body.sublist(start);
        request.response
          ..statusCode = HttpStatus.partialContent
          ..headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-${body.length - 1}/${body.length}',
          )
          ..contentLength = tail.length
          ..add(tail);
      } else {
        request.response
          ..statusCode = HttpStatus.ok
          ..contentLength = body.length
          ..add(body);
      }
      await request.response.close();
    });
    return server;
  }

  UpdateAsset assetFor(
    HttpServer server,
    List<int> body, {
    String? digest,
    String fileName = 'oasx_beta_windows.zip',
    Map<String, String> headers = const {},
  }) => UpdateAsset(
    platform: UpdatePlatform.windows,
    architecture: UpdateArchitecture.x64,
    channel: UpdateChannel.beta,
    fileName: fileName,
    url: Uri.parse('http://127.0.0.1:${server.port}/$fileName'),
    size: body.length,
    sha256: digest ?? sha256.convert(body).toString(),
    signature: 'test-signature',
    sourceId: 'beta',
    headers: headers,
  );

  test('遗留 part 文件通过 Range 续传并完成校验', () async {
    final body = utf8.encode(List.generate(4096, (i) => i % 251).join());
    final server = await serve(body);
    final asset = assetFor(
      server,
      body,
      headers: const {'authorization': 'Bearer test-token'},
    );
    final part = File(p.join(directory.path, '${asset.fileName}.part'));
    await part.writeAsBytes(body.sublist(0, 1500));
    final verifier = _Verifier(true);
    final stages = <UpdateDownloadStage>[];

    final result = await const IoUpdateDownloader().download(
      assets: [asset],
      directory: directory.path,
      verifier: verifier,
      cancelToken: UpdateCancelToken(),
      onProgress: (progress) => stages.add(progress.stage),
    );

    expect(ranges, ['bytes=1500-']);
    expect(authorizations, ['Bearer test-token']);
    expect(stages, contains(UpdateDownloadStage.verifying));
    expect(result.filePath, p.join(directory.path, asset.fileName));
    expect(await File(result.filePath).readAsBytes(), body);
    expect(await part.exists(), isFalse);
    expect(verifier.message, body);
    expect(verifier.signature, 'test-signature');
  });

  test('哈希不匹配时失败并清理下载文件', () async {
    final body = utf8.encode('a valid but rejected update payload');
    final server = await serve(body);
    final asset = assetFor(server, body, digest: 'b' * 64);

    await expectLater(
      const IoUpdateDownloader().download(
        assets: [asset],
        directory: directory.path,
        verifier: _Verifier(true),
        cancelToken: UpdateCancelToken(),
        onProgress: (_) {},
      ),
      throwsA(
        isA<UpdateDownloadException>().having(
          (error) => error.kind,
          'kind',
          UpdateDownloadFailureKind.hashMismatch,
        ),
      ),
    );
    expect(
      await File(p.join(directory.path, asset.fileName)).exists(),
      isFalse,
    );
    expect(
      await File(p.join(directory.path, '${asset.fileName}.part')).exists(),
      isFalse,
    );
  });

  test('签名拒绝时失败', () async {
    final body = utf8.encode('a valid payload with an untrusted signature');
    final server = await serve(body);
    final asset = assetFor(server, body);

    await expectLater(
      const IoUpdateDownloader().download(
        assets: [asset],
        directory: directory.path,
        verifier: _Verifier(false),
        cancelToken: UpdateCancelToken(),
        onProgress: (_) {},
      ),
      throwsA(
        isA<UpdateDownloadException>().having(
          (error) => error.kind,
          'kind',
          UpdateDownloadFailureKind.signatureMismatch,
        ),
      ),
    );
  });

  test('已有完整且可验证的文件时不重复下载', () async {
    final body = utf8.encode('already downloaded verified payload');
    final server = await serve(body);
    final asset = assetFor(server, body);
    final existing = File(p.join(directory.path, asset.fileName));
    await existing.writeAsBytes(body);

    final result = await const IoUpdateDownloader().download(
      assets: [asset],
      directory: directory.path,
      verifier: _Verifier(true),
      cancelToken: UpdateCancelToken(),
      onProgress: (_) {},
    );

    expect(ranges, isEmpty);
    expect(result.filePath, existing.path);
    expect(await existing.readAsBytes(), body);
  });
}

final class _Verifier implements UpdateSignatureVerifier {
  _Verifier(this.accept);

  final bool accept;
  List<int>? message;
  String? signature;

  @override
  Future<bool> verify(List<int> message, String signatureBase64) async {
    this.message = message;
    signature = signatureBase64;
    return accept;
  }
}
