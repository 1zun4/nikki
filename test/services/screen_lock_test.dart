import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/screen_lock.dart';

/// @agent gemini-4-neon
class _FakeLocalAuth extends LocalAuthentication {
  bool supported = true;
  bool missingPlugin = false;
  bool result = true;
  LocalAuthException? error;
  Iterable<AuthMessages>? lastMessages;
  String? lastReason;

  @override
  Future<bool> isDeviceSupported() async {
    if (missingPlugin) throw MissingPluginException();
    return supported;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<AuthMessages> authMessages = const <AuthMessages>[],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    lastReason = localizedReason;
    lastMessages = authMessages;
    if (error != null) throw error!;
    return result;
  }
}

/// @agent gemini-4-neon
void main() {
  test('passes through when device has no screen lock or plugin is absent',
      () async {
    final fake = _FakeLocalAuth()..supported = false;
    expect(await ScreenLock(fake).unlock(), isTrue);
    expect(fake.lastReason, isNull);

    fake
      ..supported = true
      ..missingPlugin = true;
    expect(await ScreenLock(fake).unlock(), isTrue);
  });

  test('localizes all Android unlock strings in English and German', () async {
    final fake = _FakeLocalAuth()..result = true;

    LocaleSettings.setLocaleSync(AppLocale.de);
    expect(await ScreenLock(fake).unlock(), isTrue);
    expect(fake.lastReason, t.screenLockReason);
    final deArgs = (fake.lastMessages!.single as AndroidAuthMessages).args;
    expect(deArgs['signInTitle'], t.screenLockTitle);
    expect(deArgs['biometricHint'], t.screenLockHint);
    expect(deArgs['cancelButton'], t.cancel);
    expect(deArgs.values, isNot(contains('Verify identity')));
    expect(deArgs.values, isNot(contains('Cancel')));

    LocaleSettings.setLocaleSync(AppLocale.en);
    expect(await ScreenLock(fake).unlock(), isTrue);
    final enArgs = (fake.lastMessages!.single as AndroidAuthMessages).args;
    expect(enArgs['signInTitle'], t.screenLockTitle);
    expect(enArgs['biometricHint'], t.screenLockHint);
    expect(enArgs['cancelButton'], t.cancel);
  });

  test('refuses when authentication is cancelled or fails', () async {
    final fake = _FakeLocalAuth()..result = false;
    expect(await ScreenLock(fake).unlock(), isFalse);

    fake.error =
        const LocalAuthException(code: LocalAuthExceptionCode.userCanceled);
    expect(await ScreenLock(fake).unlock(), isFalse);
  });
}
