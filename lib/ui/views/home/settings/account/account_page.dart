import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/account.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/i18n/helpers/server_problem_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/server.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/account/devices.dart';
import 'package:mona/ui/views/home/settings/account/enter_words_page.dart';
import 'package:mona/ui/views/home/settings/account/new_account_page.dart';
import 'package:mona/ui/views/home/settings/account/server_address_dialog.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/nested_navigator.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _AccountPageState extends State<AccountPage> {
  bool _isBusy = false;

  AccountProvider get _provider => context.read<AccountProvider>();

  Future<void> _run(Future<String?> Function() action) async {
    final address = _provider.server.address;
    setState(() => _isBusy = true);
    String? message;
    try {
      message = await action();
    } on ServerProblem catch (problem) {
      message = problem.localizedText(address);
    } on Exception {
      message = t.accountFailed;
    }
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (message == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _create() => _run(() async {
        final signUp = await _provider.server.signUp();
        if (signUp == SignUp.closed) throw ServerProblem.signUpClosed;
        if (!mounted) return null;
        Navigator.of(context).push(MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (context) => NestedNavigator(
            initialPage:
                NewAccountPage(needsInvitation: signUp == SignUp.invite),
          ),
        ));
        return null;
      });

  void _signIn() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const EnterWordsPage()));

  Future<void> _changeServer() async {
    final preferences = context.read<PreferencesService>();
    final address = await showDialog<Uri>(
      context: context,
      builder: (context) =>
          ServerAddressDialog(address: preferences.serverAddress),
    );
    if (address != null) await preferences.setServerAddress(address);
  }

  Future<void> _signInAgain() => _run(() async {
        final isSignedIn = await _provider.signInAgain();
        return isSignedIn ? t.signedIn : null;
      });

  Future<bool> _endSession(Session session) async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.signOutDevice(name: session.name),
      content: switch (session.kind) {
        SessionKind.phone => t.signOutPhoneExplanation,
        SessionKind.browser => t.signOutBrowserExplanation,
      },
      confirm: t.signOut,
    );
    if (confirmed != true || !mounted) return false;
    var ended = false;
    await _run(() async {
      ended = await _provider.endSession(session);
      return null;
    });
    return ended;
  }

  Future<void> _signOut() async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.signOutThisPhone,
      content: t.signOutThisPhoneExplanation,
      confirm: t.signOut,
    );
    if (confirmed != true || !mounted) return;
    ServerProblem? problem;
    await _run(() async {
      try {
        await _provider.signOut();
      } on ServerProblem catch (caught) {
        problem = caught;
      }
      return null;
    });
    if (problem == null || !mounted) return;
    final confirmedAgain = await Dialogs.confirmDeleteDialog(
      context: context,
      title: problem!.localizedText(_provider.server.address),
      content: t.signOutWithoutServer,
      confirm: t.signOutAnyway,
    );
    if (confirmedAgain != true || !mounted) return;
    await _run(() async {
      await _provider.signOut(tellServer: false);
      return null;
    });
  }

  Future<void> _delete() async {
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.deleteAccountQuestion,
      content: t.deleteAccountExplanation,
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      final isDeleted = await _provider.delete();
      return isDeleted ? t.accountDeleted : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AccountProvider>();
    final account = provider.account;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.account),
        bottom: _isBusy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : AbsorbPointer(
              absorbing: _isBusy,
              child: ListView(
                key: ValueKey(account != null),
                padding: pagePadding +
                    EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom),
                children: account == null
                    ? _signedOut(provider)
                    : _signedIn(provider, account),
              ),
            ),
    );
  }

  List<Widget> _signedOut(AccountProvider provider) => [
        Padding(
          padding: const EdgeInsets.all(contentInset),
          child: Text(
              provider.isUnreadable ? t.keyUnreadable : t.accountIntroduction),
        ),
        ..._explanations(),
        const SizedBox(height: borderPadding),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            TappableListTile(
              key: const ValueKey('createAccount'),
              title: t.createAccount,
              subtitle: t.createAccountDescription,
              trailing: const Icon(Symbols.person_add_rounded),
              onTap: _create,
            ),
            TappableListTile(
              key: const ValueKey('signInWithWords'),
              title: t.signInWithWords,
              subtitle: t.signInWithWordsDescription,
              trailing: const Icon(Symbols.login_rounded),
              onTap: _signIn,
            ),
            TappableListTile(
              key: const ValueKey('serverAddress'),
              title: t.server,
              subtitle:
                  context.watch<PreferencesService>().serverAddress.authority,
              trailing: const Icon(Symbols.edit_rounded),
              onTap: _changeServer,
            ),
          ],
        ),
      ];

  List<Widget> _signedIn(AccountProvider provider, Account account) => [
        _header(t.devices),
        if (provider.isSignedOut)
          M3ESegmentedColumn(
            padding: EdgeInsets.zero,
            children: [
              ListTile(
                leading: const Icon(Symbols.phonelink_erase_rounded),
                title: Text(t.signedOutElsewhere),
                subtitle: Text(t.signedOutElsewhereExplanation),
              ),
              TappableListTile(
                key: const ValueKey('signInAgain'),
                title: t.signInAgain,
                trailing: const Icon(Symbols.login_rounded),
                onTap: _signInAgain,
              ),
            ],
          )
        else
          Devices(
            key: ValueKey(account.token),
            account: account,
            endSession: _endSession,
          ),
        ..._explanations(),
        const SizedBox(height: borderPadding),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            ListTile(
              title: Text(t.server),
              subtitle: Text(account.server.authority),
            ),
            TappableListTile(
              key: const ValueKey('signOut'),
              title: t.signOutThisPhone,
              trailing: const Icon(Symbols.logout_rounded),
              onTap: _signOut,
            ),
            TappableListTile(
              key: const ValueKey('deleteAccount'),
              title: t.deleteAccount,
              trailing: Icon(
                Symbols.delete_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              onTap: _delete,
            ),
          ],
        ),
      ];

  List<Widget> _explanations() => [
        _header(t.whatTheServerLearns),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            _explanation(Symbols.visibility_rounded, t.serverLearns),
            _explanation(Symbols.visibility_off_rounded, t.serverNeverLearns),
          ],
        ),
        _header(t.whatNobodyCanRestore),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            _explanation(Symbols.key_off_rounded, t.wordsAreTheOnlyWayIn),
            _explanation(Symbols.key_rounded, t.whoeverHasTheWords),
          ],
        ),
      ];

  Widget _explanation(IconData icon, String text) => ListTile(
        leading: Icon(icon),
        title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      );

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(
            contentInset, borderPadding, contentInset, 8),
        child: Text(title),
      );
}
