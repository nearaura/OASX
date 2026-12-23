import 'dart:convert';

import 'package:oasx/update/update_manifest.dart';
import 'package:oasx/update/update_signature.dart';
import 'package:oasx/update/update_source.dart';

final class UpdateManifestSignatureVerifier {
  const UpdateManifestSignatureVerifier(this.verifier);

  final UpdateSignatureVerifier verifier;

  Future<void> verify(UpdateManifestDocument document) async {
    final signatureBytes = document.signature;
    if (signatureBytes == null) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.signature,
        'The update manifest signature is missing.',
      );
    }
    final signature = utf8.decode(signatureBytes).trim();
    final verified = await verifier.verify(document.manifest, signature);
    if (!verified) {
      throw const UpdateSourceException(
        UpdateSourceFailureKind.signature,
        'The update manifest signature does not match the release key.',
      );
    }
  }
}
