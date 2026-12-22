import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_downloader_stub.dart'
    if (dart.library.io) 'package:oasx/update/update_downloader_io.dart'
    as implementation;

export 'package:oasx/update/update_downloader_contract.dart';

UpdateDownloader createPlatformUpdateDownloader() =>
    implementation.createPlatformUpdateDownloader();
