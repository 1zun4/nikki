import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> showBackupFolderDialog(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final daily = context.read<DailyBackup>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(t.dailyBackup),
      content: Text(t.dailyBackupHint),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(t.cancel),
        ),
        TextButton(
          key: const ValueKey('chooseBackupFolder'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(t.dailyBackupChooseFolder),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await daily.chooseFolder();
  } on PlatformException {
    messenger.showSnackBar(SnackBar(content: Text(t.dailyBackupFailed)));
  }
}
