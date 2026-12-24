import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:oasx/update/update_public_key.dart';

// Verifies a detached Ed25519 signature over update bytes. 见 docs/release.md
abstract interface class UpdateSignatureVerifier {
  Future<bool> verify(List<int> message, String signatureBase64);
}

final class Ed25519UpdateSignatureVerifier implements UpdateSignatureVerifier {
  Ed25519UpdateSignatureVerifier({String? publicKeyBase64})
    : _publicKey = base64Decode(publicKeyBase64 ?? oasxUpdatePublicKeyBase64);

  final List<int> _publicKey;

  @override
  Future<bool> verify(List<int> message, String signatureBase64) async {
    try {
      final signature = base64Decode(signatureBase64.trim());
      if (signature.length != 64) return false;
      return await Ed25519().verify(
        message,
        signature: Signature(
          signature,
          publicKey: SimplePublicKey(_publicKey, type: KeyPairType.ed25519),
        ),
      );
    } on FormatException {
      return false;
    }
  }
}
