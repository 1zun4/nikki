import 'package:flutter/services.dart';

/// @agent gemini-4-neon
class DevicePrivacy {
  static const channel = MethodChannel('net.ccbluex.nikki/privacy');

  static Future<void> acquireSecure() async {
    try {
      await channel.invokeMethod<void>('acquireSecure');
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> releaseSecure() async {
    try {
      await channel.invokeMethod<void>('releaseSecure');
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> copySensitive(String text) async {
    try {
      await channel.invokeMethod<void>('copySensitive', text);
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }
}
