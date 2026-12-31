import 'dart:typed_data';

import 'package:bip39_mnemonic/bip39_mnemonic.dart';
import 'package:sodium/sodium.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class AccountSecret {
  static const wordCount = 24;

  final Uint8List bytes;

  const AccountSecret(this.bytes);

  AccountSecret.random(Sodium sodium) : bytes = sodium.randombytes.buf(32);

  static AccountSecret? fromWords(List<String> words) {
    if (words.length != wordCount) return null;
    try {
      return AccountSecret(
          Uint8List.fromList(Mnemonic.fromWords(words: words).entropy));
    } on MnemonicException {
      return null;
    }
  }

  static List<String> wordsIn(String text) => [
        for (final word
            in RegExp(r'\p{L}+', unicode: true).allMatches(text.toLowerCase()))
          word[0]!
      ];

  static bool isWord(String word) => Language.english.isValid(word);

  static bool isWordStart(String prefix) =>
      prefix.isNotEmpty &&
      Language.english.list.any((word) => word.startsWith(prefix));

  List<String> get words => Mnemonic(bytes, Language.english).words;

  SigningKey signingKey(Sodium sodium) {
    final seed = _derived(sodium, 'nikki sign-in');
    try {
      return SigningKey(sodium, sodium.crypto.sign.seedKeyPair(seed));
    } finally {
      seed.dispose();
    }
  }

  SecureKey dataKey(Sodium sodium) => _derived(sodium, 'nikki data');

  SecureKey _derived(Sodium sodium, String purpose) {
    final secret = sodium.secureCopy(bytes);
    try {
      return sodium.crypto.kdfHkdfSha256
          .expand(masterKey: secret, context: purpose, outLen: 32);
    } finally {
      secret.dispose();
    }
  }
}

/// @agent claude-opus-5-6
class SigningKey {
  final Sodium _sodium;
  final KeyPair _pair;

  const SigningKey(this._sodium, this._pair);

  Uint8List get publicKey => _pair.publicKey;

  Uint8List sign(Uint8List message) => _sodium.crypto.sign
      .detached(message: message, secretKey: _pair.secretKey);

  void dispose() => _pair.dispose();
}
