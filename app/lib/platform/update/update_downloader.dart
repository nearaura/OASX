import 'package:oasx/platform/update/update_downloader_stub.dart'
    if (dart.library.io) 'package:oasx/platform/update/update_downloader_io.dart'
    as implementation;
import 'package:oasx/update/update_downloader_contract.dart';

UpdateDownloader createPlatformUpdateDownloader() =>
    implementation.createPlatformUpdateDownloader();
