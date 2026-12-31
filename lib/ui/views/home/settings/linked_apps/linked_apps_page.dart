import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/linked_app_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/linked_apps/app_sign_in_page.dart';
import 'package:mona/ui/views/home/settings/linked_apps/health_connect_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class LinkedAppsPage extends StatelessWidget {
  static const _busy =
      SizedBox.square(dimension: 24, child: CircularProgressIndicator());

  const LinkedAppsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LinkedAppProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(t.linkedApps)),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: pagePadding +
                  EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              children: [
                for (final link in provider.links) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        contentInset, borderPadding, contentInset, 8),
                    child: Text(link.app.name),
                  ),
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    children: _tiles(context, provider, link),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(t.linkedAppsUnofficial),
                ),
              ],
            ),
    );
  }

  List<Widget> _tiles(
      BuildContext context, LinkedAppProvider provider, AppLink link) {
    final id = link.app.id;
    final problem = link.localizedProblem;
    final healthConnect = switch (link.app) {
      final HealthConnect app => app,
      _ => null,
    };
    return [
      if (healthConnect != null)
        TappableListTile(
          key: ValueKey('${id}Choose'),
          title: t.healthConnectChoose,
          subtitle: link.isSignedIn
              ? [
                  for (final value in healthConnect.chosenIn(link.tokens))
                    value.localizedName,
                ].join(', ')
              : t.healthConnectDescription,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: link.isSigningOut
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => HealthConnectPage(link, healthConnect),
                  )),
        )
      else if (link.isSignedIn)
        ListTile(
          leading: const Icon(Symbols.person_rounded),
          title: Text(t.signedInAs),
          subtitle: Text(link.user!),
        )
      else
        ListTile(
          title: Text(switch (link.app.source) {
            'scale' => t.miFitDescription,
            _ => t.yazioDescription,
          }),
        ),
      if (problem != null)
        ListTile(
          key: ValueKey('${id}Problem'),
          leading: Icon(
            Symbols.error_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(problem),
        ),
      if (healthConnect == null &&
          (!link.isSignedIn || link.needsSignIn && !link.isSigningOut))
        TappableListTile(
          key: ValueKey('${id}SignIn'),
          title:
              link.isSignedIn || link.isUnreadable ? t.signInAgain : t.signIn,
          trailing: const Icon(Symbols.login_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => AppSignInPage(link),
          )),
        ),
      if (link.isSignedIn) ...[
        if (!link.needsSignIn)
          TappableListTile(
            key: ValueKey('${id}Sync'),
            title: t.fetchNow,
            subtitle: _status(context, link),
            trailing: link.isRunning && !link.isSigningOut
                ? _busy
                : const Icon(Symbols.sync_rounded),
            onTap: link.isSigningOut ? null : () => provider.sync(link),
          ),
        TappableListTile(
          key: ValueKey('${id}SignOut'),
          title: healthConnect == null ? t.signOut : t.disconnect,
          trailing:
              link.isSigningOut ? _busy : const Icon(Symbols.logout_rounded),
          onTap: link.isSigningOut
              ? null
              : () => _signOut(context, provider, link, healthConnect),
        ),
      ],
    ];
  }

  String _status(BuildContext context, AppLink link) {
    final progress = link.progress;
    if (progress != null) {
      return t.fetchProgress(done: progress.done + 1, total: progress.total);
    }
    final lastSync = link.lastSync;
    final (:leftOut, :skippedDays) =
        link.report ?? (leftOut: 0, skippedDays: 0);
    return [
      lastSync == null
          ? t.neverFetched
          : t.lastFetched(
              date: DateFormat.yMMMd(context.intlLanguageTag)
                  .add_jm()
                  .format(lastSync)),
      if (leftOut > 0) t.appLeftOut(count: leftOut),
      if (skippedDays > 0) t.appSkippedDays(count: skippedDays),
    ].join('\n');
  }

  Future<void> _signOut(BuildContext context, LinkedAppProvider provider,
      AppLink link, HealthConnect? healthConnect) async {
    final app = link.app.name;
    final messenger = ScaffoldMessenger.of(context);
    final withData = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(healthConnect == null
            ? t.signOutOfApp(app: app)
            : t.disconnectApp(app: app)),
        content: Text(t.signOutOfAppQuestion(app: app)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.cancel),
          ),
          TextButton(
            key: const ValueKey('signOutDeleteData'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              t.deleteAppData,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          TextButton(
            key: const ValueKey('signOutKeepData'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.keepAppData),
          ),
        ],
      ),
    );
    if (withData == null) return;
    try {
      await provider.signOut(link, withData: withData);
      await healthConnect?.records.giveBack();
    } on Exception {
      messenger.showSnackBar(SnackBar(
          content: Text(
              healthConnect == null ? t.signOutFailed : t.disconnectFailed)));
    }
  }
}
