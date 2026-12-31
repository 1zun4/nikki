import 'dart:async';

import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/linked_app_provider.dart';
import 'package:mona/i18n/helpers/linked_app_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/services/linked_apps/health_records.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// @agent claude-opus-5-6
class HealthConnectPage extends StatefulWidget {
  final AppLink link;
  final HealthConnect app;

  const HealthConnectPage(this.link, this.app, {super.key});

  @override
  State<HealthConnectPage> createState() => _HealthConnectPageState();
}

/// @agent claude-opus-5-6
class _HealthConnectPageState extends State<HealthConnectPage>
    with WidgetsBindingObserver {
  late final _chosen = widget.app.chosenIn(widget.link.tokens);
  HealthAccess? _access;
  bool _wantsHistory = false;
  bool _isAsking = false;
  String? _problem;

  HealthRecords get _records => widget.app.records;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _look();
  }

  Future<void> _look() async {
    HealthAccess? access;
    String? problem;
    try {
      access = await _records.access();
    } on AppProblem catch (caught) {
      problem = caught.localizedText(widget.app);
    }
    if (!mounted) return;
    setState(() {
      _access = access ?? _access;
      _problem = problem ?? _problem;
    });
  }

  Future<void> _allow() async {
    final provider = context.read<LinkedAppProvider>();
    setState(() {
      _isAsking = true;
      _problem = null;
    });
    String? problem;
    var isConnected = false;
    try {
      await _records.ask(_chosen, history: _wantsHistory);
      final access = await _records.access();
      if (access.allowed.intersection(_chosen).isEmpty) {
        problem = t.healthConnectNothingAllowed;
      } else {
        await provider.connect(widget.link, widget.app.tokensFor(_chosen));
        isConnected = true;
      }
    } on AppProblem catch (caught) {
      problem = caught.localizedText(widget.app);
    }
    if (!mounted) return;
    if (isConnected) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isAsking = false;
      _problem = problem;
    });
  }

  Future<void> _openSettings() async {
    try {
      await _records.openSettings();
    } on AppProblem catch (caught) {
      if (mounted) {
        setState(() => _problem = caught.localizedText(widget.app));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = _access;
    return Scaffold(
      appBar: AppBar(title: Text(widget.app.name)),
      body: access == null && _problem == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: pagePadding +
                  EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              children: [
                if (access?.store == HealthStore.ready) ...[
                  Padding(
                    padding: const EdgeInsets.all(contentInset),
                    child: Text(t.healthConnectChooseHint),
                  ),
                  M3ESegmentedColumn(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final value in HealthValue.values)
                        _tick(
                          'health_${value.name}',
                          title: value.localizedName,
                          subtitle: value.localizedDescription,
                          isMissing: widget.link.isSignedIn &&
                              widget.app
                                  .chosenIn(widget.link.tokens)
                                  .contains(value) &&
                              !access!.allowed.contains(value),
                          isOn: _chosen.contains(value),
                          onChanged: (isOn) =>
                              isOn ? _chosen.add(value) : _chosen.remove(value),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: borderPadding),
                M3ESegmentedColumn(
                  padding: EdgeInsets.zero,
                  children: _actions(context, access),
                ),
              ],
            ),
    );
  }

  Widget _tick(
    String key, {
    required String title,
    required String subtitle,
    bool isMissing = false,
    required bool isOn,
    ValueChanged<bool>? onChanged,
  }) =>
      Material(
        type: MaterialType.transparency,
        child: CheckboxListTile(
          key: ValueKey(key),
          title: Text(title),
          subtitle: Text.rich(TextSpan(
            text: subtitle,
            children: [
              if (isMissing)
                TextSpan(
                  text: '\n${t.healthNotAllowed}',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          )),
          value: isOn,
          onChanged: onChanged == null || _isAsking
              ? null
              : (isOn) => setState(() => onChanged(isOn ?? false)),
        ),
      );

  List<Widget> _actions(BuildContext context, HealthAccess? access) => [
        if (access != null &&
            access.store == HealthStore.ready &&
            access.offersHistory)
          _tick(
            'health_history',
            title: t.healthConnectHistory,
            subtitle: t.healthConnectHistoryHint,
            isOn: access.hasHistory || _wantsHistory,
            onChanged:
                access.hasHistory ? null : (isOn) => _wantsHistory = isOn,
          ),
        if (_problem case final problem?)
          ListTile(
            key: const ValueKey('healthConnectPageProblem'),
            leading: Icon(
              Symbols.error_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(problem),
          ),
        ...switch (access?.store) {
          null => const [],
          HealthStore.missing => [
              ListTile(title: Text(t.healthConnectMissing)),
            ],
          HealthStore.outdated => [
              ListTile(title: Text(t.healthConnectOutdated)),
              TappableListTile(
                key: const ValueKey('healthConnectInstall'),
                title: t.healthConnectInstall,
                trailing: const Icon(Symbols.open_in_new_rounded),
                onTap: () => unawaited(launchUrl(
                  Uri.parse('https://play.google.com/store/apps/details'
                      '?id=com.google.android.apps.healthdata'),
                  mode: LaunchMode.externalApplication,
                )),
              ),
            ],
          HealthStore.ready => [
              TappableListTile(
                key: const ValueKey('healthConnectAllow'),
                title: t.healthConnectAllow,
                trailing: _isAsking
                    ? const SizedBox.square(
                        dimension: 24, child: CircularProgressIndicator())
                    : const Icon(Symbols.check_rounded),
                onTap: _isAsking || _chosen.isEmpty ? null : _allow,
              ),
              TappableListTile(
                key: const ValueKey('healthConnectOpen'),
                title: t.healthConnectOpen,
                subtitle: t.healthConnectOpenHint,
                trailing: const Icon(Symbols.open_in_new_rounded),
                onTap: _openSettings,
              ),
            ],
        },
      ];
}
