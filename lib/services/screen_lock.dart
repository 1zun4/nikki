import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
class ScreenLock {
  const ScreenLock();

  Future<bool> unlock() async {
    final lock = LocalAuthentication();
    if (!await lock.isDeviceSupported()) return true;
    try {
      return await lock.authenticate(
        localizedReason: t.screenLockReason,
        authMessages: [AndroidAuthMessages(signInTitle: t.screenLockTitle)],
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    }
  }
}
