import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/health_connect.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/mi_fit.dart';
import 'package:mona/services/linked_apps/yazio.dart';
import 'package:mona/services/secure_storage.dart';

const _pause = Duration(hours: 4);

/// @agent claude-opus-5-6
class AppLink {
  final LinkedApp app;
  String? _user;
  Map<String, String>? _tokens;
  DateTime? _lastSync;
  DateTime? _lastTry;
  AppProblem? _problem;
  AppReport? _report;
  ({int done, int total})? _progress;
  bool _isUnreadable = false;
  bool _isSigningOut = false;
  Future<void>? _running;
  FetchedDays? _days;

  AppLink._(this.app);

  String? get user => _user;

  bool get isSignedIn => _tokens != null;

  Tokens get tokens => Tokens(_tokens ?? const {});

  bool get isUnreadable => _isUnreadable;

  bool get isRunning => _running != null;

  bool get isSigningOut => _isSigningOut;

  DateTime? get lastSync => _lastSync;

  AppProblem? get problem => _problem;

  AppReport? get report => _report;

  ({int done, int total})? get progress => _progress;

  bool get needsSignIn => _isUnreadable || _problem == AppProblem.signedOut;

  bool get _isDue {
    final last = _lastTry;
    final now = clock.now();
    return last == null || last.isAfter(now) || now.difference(last) >= _pause;
  }

  void _read(Map<String, Object?> saved) {
    _tokens = Map<String, String>.from(saved['tokens'] as Map);
    _user = saved['user'] as String;
    _lastSync = DateTime.tryParse('${saved['lastSync']}');
    _lastTry = DateTime.tryParse('${saved['lastTry']}');
    _problem = AppProblem.values.asNameMap()[saved['problem']];
  }

  void _clear() {
    _user = _tokens = _lastSync = _lastTry = null;
    _problem = _report = null;
    _isUnreadable = false;
  }

  String _toJson() => jsonEncode({
        'user': _user,
        'tokens': _tokens,
        'lastSync': _lastSync?.toIso8601String(),
        'lastTry': _lastTry?.toIso8601String(),
        'problem': _problem?.name,
      });
}

/// @agent claude-opus-5-6
class LinkedAppProvider extends ChangeNotifier with WidgetsBindingObserver {
  final FlutterSecureStorage _storage;
  final Future<void> Function() _onStored;
  final List<AppLink> links;
  late final Future<void> _loaded = _load();
  bool _isLoading = true;
  bool _isDisposed = false;

  LinkedAppProvider({
    required Future<void> Function() onStored,
    FlutterSecureStorage storage = secureStorage,
    List<LinkedApp>? apps,
  })  : _onStored = onStored,
        _storage = storage,
        links = [
          for (final app in apps ??
              [
                MiFit(),
                Yazio(),
                if (defaultTargetPlatform == TargetPlatform.android)
                  const HealthConnect(),
              ])
            AppLink._(app),
        ] {
    WidgetsBinding.instance.addObserver(this);
    syncIfDue();
  }

  bool get isLoading => _isLoading;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncIfDue();
  }

  Future<void> syncIfDue() async {
    await _loaded;
    await Future.wait([
      for (final link in links)
        if (link._isDue && !link.needsSignIn) sync(link),
    ]);
  }

  Future<void> syncAll() async {
    await _loaded;
    await Future.wait(links.map(sync));
  }

  Future<void> sync(AppLink link) {
    if (!link.isSignedIn || link._isSigningOut) return Future.value();
    return link._running ??= _sync(link).whenComplete(() {
      link._running = null;
      _notify();
    });
  }

  Future<bool> signIn(AppLink link, String user, String password,
      {required AskCode askCode, bool Function()? isWanted}) async {
    final tokens =
        await (link.app as AccountApp).signIn(user, password, askCode: askCode);
    if (tokens == null) return false;
    link._days?.stop();
    await link._running;
    if (isWanted?.call() == false) return false;
    final days = await _daysOf(link);
    if (link._user != user) await days.forget(withData: false);
    final wasUnreadable = link._isUnreadable;
    link
      .._clear()
      .._user = user
      .._tokens = tokens;
    try {
      if (wasUnreadable) await _storage.delete(key: link.app.id);
      await _save(link);
    } on Object {
      link._clear();
      link._isUnreadable = wasUnreadable;
      _notify();
      throw AppProblem.notStored;
    }
    _notify();
    unawaited(sync(link));
    return true;
  }

  Future<void> connect(AppLink link, Map<String, String> tokens) async {
    final (earlier, user) = (link._tokens, link._user);
    link
      .._tokens = {...?earlier, ...tokens}
      .._user = user ?? '';
    try {
      if (link._isUnreadable) await _storage.delete(key: link.app.id);
      await _save(link);
    } on Object {
      link
        .._tokens = earlier
        .._user = user;
      _notify();
      throw AppProblem.notStored;
    }
    link
      .._isUnreadable = false
      .._problem = null;
    _notify();
    unawaited((link._running ?? Future.value()).then((_) => sync(link)));
  }

  Future<void> signOut(AppLink link, {required bool withData}) async {
    link._isSigningOut = true;
    link._days?.stop();
    _notify();
    try {
      await link._running;
      await _storage.delete(key: link.app.id);
      await (await _daysOf(link)).forget(withData: withData);
      link._clear();
      await _onStored();
    } finally {
      link._isSigningOut = false;
      _notify();
    }
  }

  Future<void> _load() async {
    for (final link in links) {
      try {
        final saved = await _storage.read(key: link.app.id);
        if (saved != null) {
          link._read(jsonDecode(saved) as Map<String, Object?>);
        }
      } on Object {
        link._clear();
        link._isUnreadable = true;
      }
    }
    _isLoading = false;
    _notify();
  }

  Future<void> _sync(AppLink link) async {
    link._report = null;
    _notify();
    AppProblem? problem;
    try {
      final days = link._days = await _daysOf(link);
      if (link._isSigningOut) days.stop();
      final tokens = Tokens(link._tokens!, save: (renewed) async {
        link._tokens = {...?link._tokens, ...renewed};
        await _save(link);
      });
      link._report =
          await link.app.sync(tokens, days, onProgress: (done, total) {
        link._progress = (done: done, total: total);
        _notify();
      });
      link._lastSync = clock.now();
    } on AppProblem catch (caught) {
      problem = caught;
    } on Object {
      problem = AppProblem.failed;
    }
    link._progress = null;
    if (problem != AppProblem.unreachable && problem != AppProblem.signedOut) {
      link._lastTry = clock.now();
    }
    link._problem = problem;
    try {
      await _save(link);
    } on AppProblem catch (caught) {
      link._problem ??= caught;
    }
    if (!_isDisposed) await _onStored();
  }

  Future<FetchedDays> _daysOf(AppLink link) async =>
      FetchedDays(await AppDatabase.getInstance().database, link.app.source);

  Future<void> _save(AppLink link) async {
    try {
      await _storage.write(key: link.app.id, value: link._toJson());
    } on Object {
      throw AppProblem.notStored;
    }
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    for (final link in links) {
      link._days?.stop();
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
