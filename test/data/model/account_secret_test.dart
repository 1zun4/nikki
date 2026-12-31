import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/account_secret.dart';
import 'package:sodium/sodium.dart';

const _sentence = 'abandon amount liar amount expire adjust cage candy arch '
    'gather drum bullet absurd math era live bid rhythm alien crouch range '
    'attend journey unaware';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
void main() {
  late Sodium sodium;
  final secret = AccountSecret(
      Uint8List.fromList([for (var byte = 0; byte < 32; byte++) byte]));

  setUpAll(() async => sodium = await SodiumInit.init());

  String hex(Uint8List bytes) =>
      [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();

  test('the same words always lead to the same keys', () {
    final key = secret.signingKey(sodium);
    final dataKey = secret.dataKey(sodium);

    expect(secret.words, _sentence.split(' '));
    expect(hex(key.publicKey),
        'fc934938fdfb636006b443772fbde742a4b2be07ffad7f53ab1b4150416c6183');
    expect(hex(dataKey.extractBytes()),
        '36e11c4cf44fc015077cdcb6d9517e4afcc51d77f24849b9ae58acfcd42b6f8f');
  });

  test('the public key checks what was signed', () {
    final key = secret.signingKey(sodium);
    final message = utf8.encode('message');

    expect(
      sodium.crypto.sign.verifyDetached(
        message: message,
        signature: key.sign(message),
        publicKey: key.publicKey,
      ),
      isTrue,
    );
  });

  test('every secret comes back from its words', () {
    final seen = <String>{};
    for (var i = 0; i < 100; i++) {
      final secret = AccountSecret.random(sodium);
      expect(secret.words, hasLength(24));
      expect(AccountSecret.fromWords(secret.words)!.bytes, secret.bytes);
      seen.add(secret.words.join(' '));
    }
    expect(seen, hasLength(100));
  });

  test('words are found however they are written down', () {
    final words = _sentence.split(' ');
    for (final text in [
      _sentence,
      '  ${_sentence.toUpperCase()}\n',
      words.join('\n'),
      words.join(', '),
      [for (final (index, word) in words.indexed) '${index + 1}. $word']
          .join('\n'),
      [for (final (index, word) in words.indexed) '${index + 1}$word'].join(),
    ]) {
      expect(AccountSecret.wordsIn(text), words, reason: text);
    }
    expect(AccountSecret.wordsIn(' 1. '), isEmpty);
  });

  test('umlauts stay part of the word instead of splitting it', () {
    expect(AccountSecret.wordsIn('abändon'), ['abändon']);
    expect(AccountSecret.wordsIn('ähead'), ['ähead']);
    expect(AccountSecret.wordsIn('öpen straße'), ['öpen', 'straße']);
    expect(AccountSecret.isWord('ähead'), isFalse);
    expect(AccountSecret.isWordStart('u'), isTrue);
    expect(AccountSecret.isWordStart('unaw'), isTrue);
    expect(AccountSecret.isWordStart('unawre'), isFalse);
    expect(AccountSecret.isWordStart('ähead'), isFalse);
    expect(AccountSecret.isWordStart(''), isFalse);
  });

  test('wrong words are refused', () {
    final words = _sentence.split(' ');
    for (final wrong in [
      <String>[],
      words.take(23).toList(),
      [...words, 'abandon'],
      words.take(12).toList(),
      [...words.take(23), 'unawares'],
      [...words.take(23), 'abandon'],
      [words[1], words[0], ...words.skip(2)],
    ]) {
      expect(AccountSecret.fromWords(wrong), isNull, reason: wrong.join(' '));
    }
  });
}
