import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/account.dart';
import 'package:mona/data/model/session.dart';
import 'package:mona/data/providers/account_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/server_problem_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/server.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class Devices extends StatefulWidget {
  final Account account;
  final Future<bool> Function(Session) endSession;

  const Devices({super.key, required this.account, required this.endSession});

  @override
  State<Devices> createState() => _DevicesState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _DevicesState extends State<Devices> {
  late Future<List<Session>> _sessions = _fetch();

  Future<List<Session>> _fetch() => context.read<AccountProvider>().sessions();

  void _refresh() => setState(() {
        _sessions = _fetch();
      });

  Future<void> _end(Session session) async {
    final ended = await widget.endSession(session);
    if (ended && mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _sessions,
      builder: (context, snapshot) => M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        children: switch (snapshot) {
          AsyncSnapshot(connectionState: ConnectionState.waiting) => [
              const Padding(
                padding: EdgeInsets.all(contentInset),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          AsyncSnapshot(:final data?) => data.map(_device).toList(),
          _ => [
              TappableListTile(
                key: const ValueKey('fetchDevicesAgain'),
                title: switch (snapshot.error) {
                  final ServerProblem problem =>
                    problem.localizedText(widget.account.server),
                  _ => t.accountFailed,
                },
                subtitle: t.tryAgain,
                trailing: const Icon(Symbols.refresh_rounded),
                onTap: _refresh,
              ),
            ],
        },
      ),
    );
  }

  Widget _device(Session session) {
    final isThisPhone = session.id == widget.account.session;
    final time = DateFormat.yMMMd(context.intlLanguageTag)
        .addPattern(MediaQuery.alwaysUse24HourFormatOf(context) ? 'Hm' : 'jm')
        .format(session.lastUsedAt.toLocal());
    final (icon, rights) = switch (session.kind) {
      SessionKind.phone => (Symbols.smartphone_rounded, t.phoneMayDoEverything),
      SessionKind.browser => (
          Symbols.computer_rounded,
          t.browserMayUseTheDiary
        ),
    };
    return TappableListTile(
      key: ValueKey('device_${session.id}'),
      leading: CircleAvatar(child: Icon(icon)),
      title: session.name,
      subtitle: '${isThisPhone ? t.thisPhone : t.lastUsed(time: time)}'
          '\n$rights',
      trailing: isThisPhone
          ? null
          : Tooltip(
              message: t.signOut,
              child: Icon(Symbols.logout_rounded, semanticLabel: t.signOut),
            ),
      onTap: isThisPhone ? null : () => _end(session),
    );
  }
}
