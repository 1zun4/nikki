import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/linked_apps/answer.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';

const _clientId = '428135909242707968';
const _callback = 'https://api-mifit-cn.huami.com/huami.health.loginview.do';
const _defaultHost = 'api-mifit.zepp.com';
const _mostPages = 500;
const _units = {
  MeasurementKind.weight: 'kg',
  MeasurementKind.fatPct: '%',
  MeasurementKind.muscle: 'kg',
  MeasurementKind.waterPct: '%',
  MeasurementKind.visceralFat: '',
  MeasurementKind.bone: 'kg',
};

/// @agent claude-opus-5-6
typedef WeighIn = ({
  int seconds,
  DateTime time,
  Map<MeasurementKind, double> values,
});

/// @agent claude-opus-5-6
class MiFit implements AccountApp {
  static final _random = Random.secure();
  static final _dataHost = RegExp(r'^[a-z0-9.-]+\.(zepp|huami)\.com$');
  static final _printable = RegExp(r'^[\x21-\x3A\x3C-\x7E]{1,4096}$');

  final http.Client _client;
  final Uri _account;
  final Uri _login;
  final Uri? _data;

  MiFit({
    http.Client? client,
    Uri? account,
    Uri? login,
    Uri? data,
  })  : _client = client ?? http.Client(),
        _account = account ?? Uri.https('account.xiaomi.com'),
        _login = login ?? Uri.https('account.zepp.com'),
        _data = data;

  @override
  String get id => 'mi_fit';

  @override
  String get name => 'Mi Fit';

  @override
  String get source => 'scale';

  Uri get _authorize => _account.replace(
      path: '/oauth2/authorize',
      query: '_json=true&client_id=$_clientId&pt=1'
          '&redirect_uri=$_callback&response_type=code');

  @override
  Future<Map<String, String>?> signIn(String user, String password,
      {required AskCode askCode}) async {
    final device = _hex(16);
    final form = await _xiaomi('GET', await _loginAddress(), follow: true);
    final answer = await _xiaomi(
      'POST',
      _account.replace(path: '/pass/serviceLoginAuth2'),
      cookies: {'deviceId': device},
      form: {
        '_json': 'true',
        'hash': '${md5.convert(utf8.encode(password))}'.toUpperCase(),
        for (final name in ['sid', 'callback', '_sign', 'qs'])
          name: textIn(form[name]) ?? '',
        'user': user,
      },
    );

    final location = switch (answer) {
      {'location': final String location} when location.isNotEmpty => location,
      {'notificationUrl': final String challenge} when challenge.isNotEmpty =>
        await _verify(_xiaomiAddress(challenge), device, askCode),
      {'captchaUrl': final String captcha} when captcha.isNotEmpty =>
        throw AppProblem.needsBrowser,
      _ => throw AppProblem.wrongPassword,
    };
    if (location == null) return null;

    final (:code, :userId, :passToken) = await _follow(location, const {});
    final tokens = {
      'device': device,
      if (userId != null && passToken != null) ...{
        'xiaomiUser': userId,
        'xiaomiPass': passToken,
      },
    };
    if (code != null) return {...tokens, ...await _exchange(code)};
    if (userId == null || passToken == null) throw AppProblem.failed;
    return {...tokens, ...await _renewed(Tokens(tokens))};
  }

  @override
  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress}) async {
    final (:weighIns, :leftOut) = await this.weighIns(tokens, days);
    final times = await days.weighInTimes();
    final byDay = SplayTreeMap<String, List<Measurement>>();
    for (final weighIn in weighIns) {
      final time = times[weighIn.seconds] ?? weighIn.time;
      (byDay[dayOf(time)] ??= []).addAll([
        for (final MapEntry(key: kind, :value) in weighIn.values.entries)
          Measurement(
            id: 0,
            time: time,
            kind: kind,
            value: value,
            unit: _units[kind]!,
            source: source,
            key: '${weighIn.seconds}/${kind.dbName}',
          ),
      ]);
    }

    final known = await days.measured();
    final oldest = byDay.firstKey();
    final today = dayOf(clock.now());
    final changed = [
      for (final day in {
        ...byDay.keys,
        if (oldest != null)
          ...known.keys.where(
              (day) => day.compareTo(oldest) > 0 && day.compareTo(today) <= 0),
      })
        if (byDay[day] ?? const <Measurement>[] case final measurements)
          if (contentOf([
            for (final it in measurements) [it.key, it.value],
          ])
              case final content when content != known[day])
            FetchedDay(day,
                kinds: _units.keys.toSet(),
                measurements: measurements,
                measured: content),
    ];
    if (changed.isNotEmpty) await days.store(changed);
    return (leftOut: leftOut, skippedDays: 0);
  }

  Future<({List<WeighIn> weighIns, int leftOut})> weighIns(
      Tokens tokens, FetchedDays days) async {
    final sieve = Sieve();
    final weighIns = <int, WeighIn>{};
    var until = clock.now().millisecondsSinceEpoch ~/ 1000;
    for (var page = 0; until > 0; page++) {
      if (page == _mostPages) throw AppProblem.nonsense;
      if (days.isStopped) throw AppProblem.signedOut;
      final answer = mapIn(await _records(tokens, until));
      for (final item in listIn(answer['items'])) {
        if (_isOfOtherType(item)) continue;
        final before = sieve.leftOut;
        final weighIn = _weighIn(item, sieve);
        if (weighIn == null) {
          sieve.leftOut = before + 1;
        } else {
          weighIns[weighIn.seconds] = weighIn;
        }
      }
      final next = num.tryParse('${answer['next']}')?.toInt() ?? 0;
      if (next >= until) break;
      until = next;
    }
    return (weighIns: [...weighIns.values], leftOut: sieve.leftOut);
  }

  bool _isOfOtherType(Object? item) => switch (item) {
        {'weightType': final Object type} => '$type' != '0',
        _ => false,
      };

  WeighIn? _weighIn(Object? item, Sieve sieve) {
    if (item
        case {
          'generatedTime': final Object stamp,
          'summary': final Map<String, Object?> summary,
        }) {
      final seconds = sieve.number(stamp, max: 1e11)?.toInt();
      if (seconds == null) return null;
      final time =
          sieve.time(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));
      final weight = sieve.positive(summary['weight'], max: 1000);
      if (time == null || weight == null) return null;
      return (
        seconds: seconds,
        time: time,
        values: _values(weight, summary, sieve),
      );
    }
    return null;
  }

  Map<MeasurementKind, double> _values(
      double weight, Map<String, Object?> summary, Sieve sieve) {
    final values = {
      MeasurementKind.weight: weight,
      MeasurementKind.fatPct: sieve.positive(summary['fatRate'], max: 100),
      MeasurementKind.muscle: sieve.positive(summary['muscleRate'], max: 1000),
      MeasurementKind.waterPct:
          sieve.positive(summary['bodyWaterRate'], max: 100),
      MeasurementKind.visceralFat:
          sieve.positive(summary['visceralFat'], max: 1000),
      MeasurementKind.bone: sieve.positive(summary['boneMass'], max: 1000),
    };
    return {
      for (final MapEntry(key: kind, :value) in values.entries)
        if (value != null) kind: double.parse(value.toStringAsFixed(2)),
    };
  }

  Future<Object?> _records(Tokens tokens, int until) async {
    Future<Answer> ask() => _client.ask(
          'GET',
          (_data ?? Uri.https(tokens['host']!)).replace(
            pathSegments: [
              'users',
              tokens['user']!,
              'members',
              '-1',
              'weightRecords',
            ],
            queryParameters: {'limit': '200', 'toTime': '$until'},
          ),
          headers: {'apptoken': tokens['app']!},
        );
    bool isRejected(Answer answer) =>
        answer.status == 401 || answer.status == 403;

    var answer = await ask();
    if (isRejected(answer)) {
      await tokens.renew(await _renewed(tokens));
      answer = await ask();
      if (isRejected(answer)) throw AppProblem.signedOut;
    }
    answer.check();
    return answer.json();
  }

  Future<Map<String, String>> _renewed(Tokens tokens) async {
    final user = tokens['xiaomiUser'];
    final pass = tokens['xiaomiPass'];
    if (user == null || pass == null) throw AppProblem.signedOut;
    final cookies = {
      'userId': user,
      'passToken': pass,
      'deviceId': tokens['device']!,
    };
    final direct = await _client
        .ask('GET', _authorize, headers: {'cookie': _cookieHeader(cookies)});
    if (direct.status >= 400) direct.check();
    var code = _codeIn(direct.location);
    if (code == null && !direct.isEmpty) {
      final answer = await _xiaomi('GET', _loginAddressIn(_decoded(direct)),
          cookies: cookies);
      if (answer['location'] case final String location
          when location.isNotEmpty) {
        (:code, userId: _, passToken: _) = await _follow(location, cookies);
      }
    }
    if (code == null) throw AppProblem.signedOut;
    return _exchange(code);
  }

  Future<String?> _verify(Uri challenge, String device, AskCode askCode) async {
    final list = await _client.ask(
        'GET',
        challenge.replace(
            path: challenge.path.replaceFirst(
                '/fe/service/identity/authStart', '/identity/list')),
        followRedirects: true);
    list.check();
    final session = _cookiesOf(list)['identity_session'];
    if (session == null) throw AppProblem.nonsense;
    final (flag, kind) = switch (_decoded(list)['flag']) {
      4 => ('4', 'Phone'),
      8 => ('8', 'Email'),
      _ => throw AppProblem.needsBrowser,
    };

    final cookies = {'identity_session': session};
    final verify = _account.replace(path: '/identity/auth/verify$kind');
    final info = await _xiaomi('GET',
        verify.replace(queryParameters: {'_flag': flag, '_json': 'true'}),
        cookies: cookies);
    final sent = await _xiaomi(
        'POST', _account.replace(path: '/identity/auth/send${kind}Ticket'),
        cookies: cookies, form: {'_json': 'true', 'icode': '', 'retry': '0'});
    if (sent['code'] != 0) throw AppProblem.busy;

    final target =
        textIn(info['maskedEmail']) ?? textIn(info['maskedPhone']) ?? '';
    for (var again = false;; again = true) {
      final ticket = await askCode(target, again: again);
      if (ticket == null) return null;
      final verified = await _xiaomi('POST', verify, cookies: {
        ...cookies,
        'deviceId': device
      }, form: {
        '_flag': flag,
        'ticket': ticket.trim(),
        'trust': 'true',
        '_json': 'true',
      });
      if (textIn(verified['location']) case final location?) return location;
    }
  }

  Future<({String? code, String? userId, String? passToken})> _follow(
      String start, Map<String, String> cookies) async {
    var address = _uriIn(start, _account);
    var jar = cookies;
    for (var hop = 0; hop < 15; hop++) {
      final code = _codeIn('$address');
      if (code != null) {
        return (code: code, userId: jar['userId'], passToken: jar['passToken']);
      }
      final isXiaomi = _isXiaomi(address);
      final answer = await _client.ask('GET', address, headers: {
        'user-agent': 'Android-6.14.0',
        if (isXiaomi && jar.isNotEmpty) 'cookie': _cookieHeader(jar),
      });
      if (isXiaomi) jar = {...jar, ..._cookiesOf(answer)};
      final location = answer.location;
      if (location == null) break;
      address = _uriIn(location, address);
    }
    return (code: null, userId: jar['userId'], passToken: jar['passToken']);
  }

  Future<Map<String, String>> _exchange(String code) async {
    final answer = await _client.ask(
      'POST',
      _login.replace(path: '/v2/client/login'),
      form: {
        'app_name': 'com.xiaomi.hm.health',
        'app_version': '6.14.0',
        'code': code,
        'country_code': 'DE',
        'device_id': _uuid(),
        'device_model': 'phone',
        'dn': _defaultHost,
        'grant_type': 'request_token',
        'third_name': 'xiaomi-hm-mifit',
      },
    );
    answer.check();
    final login = mapIn(answer.json());
    return switch (login['token_info']) {
      {'app_token': final String app, 'user_id': final Object user}
          when _printable.hasMatch(app) && _printable.hasMatch('$user') =>
        {'app': app, 'user': '$user', 'host': _hostIn(login['domains'])},
      _ => throw AppProblem.failed,
    };
  }

  String _hostIn(Object? domains) {
    final hosts = [
      if (domains is List<Object?>)
        for (final domain in domains)
          if (domain case {'host': final String host}
              when _dataHost.hasMatch(host))
            (
              host: host,
              isMiFit: host.contains('mifit') ||
                  '${domain['cnames']}'.contains('api-mifit'),
            ),
    ];
    return (hosts.where((it) => it.isMiFit).firstOrNull ?? hosts.firstOrNull)
            ?.host ??
        _defaultHost;
  }

  Future<Uri> _loginAddress() async =>
      _loginAddressIn(await _xiaomi('GET', _authorize, follow: true));

  Uri _loginAddressIn(Map<String, Object?> answer) => switch (answer['data']) {
        {'oauthLoginUrl': final String address} => _xiaomiAddress(address),
        _ => throw AppProblem.nonsense,
      };

  Future<Map<String, Object?>> _xiaomi(
    String method,
    Uri address, {
    Map<String, String> cookies = const {},
    Map<String, String>? form,
    bool follow = false,
  }) async {
    final answer = await _client.ask(
      method,
      address,
      headers: {if (cookies.isNotEmpty) 'cookie': _cookieHeader(cookies)},
      form: form,
      followRedirects: follow,
    );
    if (answer.status >= 400) answer.check();
    return _decoded(answer);
  }

  Map<String, Object?> _decoded(Answer answer) =>
      mapIn(answer.json(prefix: '&&&START&&&'));

  Uri _xiaomiAddress(String text) {
    final address = _uriIn(text, _account);
    return _isXiaomi(address) ? address : throw AppProblem.nonsense;
  }

  Uri _uriIn(String text, Uri from) {
    final Uri address;
    try {
      address = from.resolve(text);
    } on FormatException {
      throw AppProblem.nonsense;
    }
    return address.isScheme('https') || address.isScheme(_account.scheme)
        ? address
        : throw AppProblem.nonsense;
  }

  bool _isXiaomi(Uri address) {
    if (!address.isScheme(_account.scheme)) return false;
    return address.host == _account.host ||
        address.host.endsWith('.xiaomi.com') &&
            _account.host.endsWith('.xiaomi.com');
  }

  String? _codeIn(String? location) {
    final address = Uri.tryParse(location ?? '');
    if (address == null || !address.host.endsWith('.huami.com')) return null;
    return textIn(address.queryParameters['code']);
  }

  Map<String, String> _cookiesOf(Answer answer) => {
        for (final cookie in answer.cookies)
          if (cookie.split(';').first.split('=')
              case [final name, ...final value])
            if (_printable.hasMatch(value.join('=')))
              name.trim(): value.join('='),
      };

  String _cookieHeader(Map<String, String> cookies) => [
        for (final MapEntry(key: name, :value) in cookies.entries)
          '$name=$value',
      ].join('; ');

  String _hex(int length) => [
        for (var i = 0; i < length; i++) _random.nextInt(16).toRadixString(16),
      ].join();

  String _uuid() => '${_hex(8)}-${_hex(4)}-4${_hex(3)}'
      '-${'89ab'[_random.nextInt(4)]}${_hex(3)}-${_hex(12)}';
}
