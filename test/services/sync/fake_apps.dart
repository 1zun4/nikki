import 'dart:convert';
import 'dart:io';

/// @agent claude-opus-5-6
class FakeApps {
  final HttpServer _server;
  final Uri address;
  final asked = <String>[];
  final sentCookies = <String, String?>{};

  String password = 'correct horse';
  String? codeWanted;
  bool wantsPuzzle = false;
  bool knowsXiaomiPass = true;
  bool knowsRefresh = true;
  String appToken = 'app-token-secret-1';
  String accessToken = 'access-token-secret-1';
  final secrets = <String>{
    'correct horse',
    'pass-token-secret',
    'identity-secret',
  };

  List<Object?> weighIns = [];
  int pageSize = 200;
  List<Object?> eaten = [];
  List<Object?> moved = [];
  List<Object?> weights = [];
  Map<String, Object?> diary = {};
  Map<String, num> water = {};
  Map<String, Object?> products = {};
  Map<String, Object?> recipes = {};
  final broken = <String, (int, List<int>)>{};
  Future<void> Function(String path)? onRequest;

  FakeApps._(this._server)
      : address = Uri.parse('http://127.0.0.1:${_server.port}') {
    _server.listen(_handle);
  }

  static Future<FakeApps> start() async =>
      FakeApps._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  Future<void> stop() => _server.close(force: true);

  int count(String part) => asked.where((it) => it.contains(part)).length;

  void breakWith(String part, String body, {int status = 200}) =>
      broken[part] = (status, utf8.encode(body));

  void rejectTokens() {
    appToken = '${appToken}x';
    accessToken = '${accessToken}x';
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final body = await utf8.decodeStream(request);
      final path = request.uri.path;
      asked.add('${request.method} ${request.uri}');
      sentCookies[path] = request.headers.value('cookie');
      secrets.addAll([appToken, accessToken, 'refresh-$accessToken']);
      await onRequest?.call('${request.uri}');
      for (final MapEntry(key: part, value: (status, bytes))
          in broken.entries) {
        if ('${request.uri}'.contains(part)) {
          response.statusCode = status;
          response.add(bytes);
          return;
        }
      }
      await _answer(request, path, body);
    } finally {
      await response.close();
    }
  }

  Future<void> _answer(HttpRequest request, String path, String body) async {
    final response = request.response;
    final base = 'http://${request.headers.value('host')}';
    void say(Object? json, {bool isXiaomi = false}) => response.add(
        utf8.encode('${isXiaomi ? '&&&START&&&' : ''}${jsonEncode(json)}'));
    void refuse(int status) => response.statusCode = status;

    switch (path) {
      case '/oauth2/authorize':
        say({
          'data': {'oauthLoginUrl': '$base/pass/serviceLogin'},
        }, isXiaomi: true);
      case '/pass/serviceLogin':
        final cookie = request.headers.value('cookie') ?? '';
        say(
          cookie.contains('passToken=pass-token-secret') && knowsXiaomiPass
              ? {'location': '$base/sts'}
              : {'sid': 's', 'callback': 'c', '_sign': 'x', 'qs': 'q'},
          isXiaomi: true,
        );
      case '/pass/serviceLoginAuth2':
        final form = Uri.splitQueryString(body);
        say(
          form['hash'] != _md5OfPassword
              ? {'code': 70016, 'desc': 'wrong'}
              : wantsPuzzle
                  ? {'code': 87001, 'captchaUrl': '/pass/getCode'}
                  : codeWanted != null
                      ? {
                          'code': 0,
                          'notificationUrl':
                              '$base/fe/service/identity/authStart?context=1',
                        }
                      : {'code': 0, 'location': '$base/sts'},
          isXiaomi: true,
        );
      case '/identity/list':
        response.headers
            .add('set-cookie', 'identity_session=identity-secret; Path=/');
        say({'flag': 8}, isXiaomi: true);
      case '/identity/auth/verifyEmail' when request.method == 'GET':
        say({'maskedEmail': 'm***@example.org'}, isXiaomi: true);
      case '/identity/auth/sendEmailTicket':
        say({'code': 0}, isXiaomi: true);
      case '/identity/auth/verifyEmail':
        say(
          Uri.splitQueryString(body)['ticket'] == codeWanted
              ? {'code': 0, 'location': '$base/sts'}
              : {'code': 70014, 'desc': 'wrong code'},
          isXiaomi: true,
        );
      case '/sts':
        response.headers
          ..add('set-cookie',
              'passToken=pass-token-secret; Expires=Thu, 01 Jan 2099 00:00:00 GMT')
          ..add('set-cookie', 'userId=77; Path=/');
        refuse(302);
        response.headers.add('location',
            'https://api-mifit-cn.huami.com/huami.health.loginview.do?code=oauth-code');
      case '/v2/client/login':
        say({
          'token_info': {'app_token': appToken, 'user_id': '4711'},
          'domains': [
            {
              'host': 'evil.example.org',
              'cnames': <String>['api-mifit']
            },
            {'host': 'api-mifit-de2.zepp.com'},
          ],
        });
      case '/users/4711/members/-1/weightRecords':
        if (request.headers.value('apptoken') != appToken) return refuse(401);
        final until = int.parse(request.uri.queryParameters['toTime']!);
        final older = [
          for (final it in weighIns)
            if (it is! Map || _seconds(it) == null || _seconds(it)! < until) it,
        ];
        final page = older.take(pageSize).toList();
        say({
          'items': page,
          'next': older.length > pageSize ? _seconds(page.last! as Map) : 0,
        });
      case '/v9/oauth/token':
        final grant = jsonDecode(body) as Map;
        final isGranted = grant['grant_type'] == 'password'
            ? grant['password'] == password
            : knowsRefresh &&
                '${grant['refresh_token']}'.startsWith('refresh-access');
        if (!isGranted) return refuse(400);
        say({
          'access_token': accessToken,
          'refresh_token': 'refresh-$accessToken',
        });
      default:
        if (request.headers.value('authorization') != 'Bearer $accessToken') {
          return refuse(401);
        }
        final day = request.uri.queryParameters['date'];
        final id = Uri.decodeComponent(path.split('/').last);
        switch (path) {
          case '/v9/user':
            say({'registration_date': '2026-01-01 10:00:00'});
          case '/v9/user/consumed-items/nutrients-daily':
            say(eaten);
          case '/v9/user/exercises/summary-daily':
            say(moved);
          case '/v9/user/bodyvalues/weight':
            say(weights);
          case '/v9/user/consumed-items':
            say(diary[day] ??
                {
                  'products': <Object>[],
                  'recipe_portions': <Object>[],
                  'simple_products': <Object>[],
                });
          case '/v9/user/water-intake' when water[day] != null:
            say({'water_intake': water[day]});
          case _ when path.startsWith('/v9/products/') && products[id] != null:
            say(products[id]);
          case _
              when path.startsWith('/v9/user/recipes/') && recipes[id] != null:
            say(recipes[id]);
          default:
            refuse(404);
        }
    }
  }

  static const _md5OfPassword = '3CB4E732631F47E6EB961F34554B7CDE';

  static num? _seconds(Map<Object?, Object?> item) =>
      num.tryParse('${item['generatedTime']}');
}

/// @agent claude-opus-5-6
class RoutedToFake extends HttpOverrides {
  final FakeApps _apps;

  RoutedToFake(this._apps);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (_, __, ___) =>
            Socket.startConnect(_apps.address.host, _apps.address.port);
}

/// @agent claude-opus-5-6
Map<String, Object?> weighIn(DateTime time, Object? weight,
        [Map<String, Object?> more = const {}]) =>
    {
      'generatedTime': time.millisecondsSinceEpoch ~/ 1000,
      'weightType': 0,
      'summary': {'weight': weight, ...more},
    };

/// @agent claude-opus-5-6
Map<String, Object?> eatenDay(String date, num energy) => {
      'date': date,
      'energy': energy,
      'energy_goal': 2100,
      'carb': 210.5,
      'protein': 80,
      'fat': 60,
    };

/// @agent claude-opus-5-6
Map<String, Object?> eatenProduct(String id, String product, num amount,
        {String daytime = 'breakfast', String date = '2026-06-02 08:10:00'}) =>
    {
      'id': id,
      'product_id': product,
      'date': date,
      'daytime': daytime,
      'amount': amount,
      'serving': 'gram',
      'serving_quantity': amount,
    };
