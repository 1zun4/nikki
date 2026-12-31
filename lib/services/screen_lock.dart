import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class ScreenLock {
  final LocalAuthentication? _lock;

  const ScreenLock([this._lock]);

  Future<bool> unlock() async {
    if (kIsWeb) return true;
    final lock = _lock ?? LocalAuthentication();
    final bool supported;
    try {
      supported = await lock.isDeviceSupported();
    } on MissingPluginException {
      return true;
    }
    if (!supported) return true;
    try {
      return await lock.authenticate(
        localizedReason: t.screenLockReason,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: t.screenLockTitle,
            signInHint: t.screenLockHint,
            cancelButton: t.cancel,
          ),
        ],
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    }
  }
}
