import 'dart:collection';

import 'package:clock/clock.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/services/linked_apps/answer.dart';
import 'package:mona/services/linked_apps/fetched_days.dart';
import 'package:mona/services/linked_apps/linked_app.dart';
import 'package:mona/services/linked_apps/nutrients.dart';
import 'package:mona/util/string_parsing.dart';

const _clientId = '1_4hiybetvfksgw40o0sog4s884kwc840wwso8go4k8c04goo4c';
const _clientSecret = '6rok2m65xuskgkgogw40wkkk8sw0osg84s8cggsc4woos4s8o';
const _source = 'yazio';
const _eatenKinds = [
  MeasurementKind.energy,
  MeasurementKind.energyGoal,
  MeasurementKind.carbs,
  MeasurementKind.protein,
  MeasurementKind.fat,
];
const _movedKinds = [MeasurementKind.steps, MeasurementKind.activeEnergy];

/// @agent claude-opus-5-6
typedef EatenDay = ({List<Meal> meals, double? water});

/// @agent claude-opus-5-6
class Yazio implements AccountApp {
  static final _printable = RegExp(r'^[\x21-\x7E]{1,4096}$');

  static const _collections = [
    'products',
    'recipe_portions',
    'simple_products',
  ];

  final http.Client _client;
  final Uri _address;
  Future<void>? _renewing;

  Yazio({http.Client? client, Uri? address})
      : _client = client ?? http.Client(),
        _address = address ?? Uri.https('yzapi.yazio.com');

  @override
  String get id => 'yazio';

  @override
  String get name => 'YAZIO';

  @override
  String get source => _source;

  @override
  Future<Map<String, String>?> signIn(String user, String password,
      {required AskCode askCode}) async {
    final tokens = await _token({
      'username': user,
      'password': password,
      'grant_type': 'password',
    }, rejected: AppProblem.wrongPassword);
    final account = mapIn(await _get(Tokens(tokens), '/user'));
    return {
      ...tokens,
      'since': Sieve().day(account['registration_date']) ?? '2010-01-01',
    };
  }

  @override
  Future<AppReport> sync(Tokens tokens, FetchedDays days,
      {void Function(int done, int total)? onProgress}) async {
    final sieve = Sieve();
    final eaten = await this.eaten(tokens, sieve);
    final moved = await this.moved(tokens, sieve);
    final weights = <String, List<Measurement>>{};
    for (final (:time, :weight) in await this.weights(tokens, sieve)) {
      final sameDay = weights[dayOf(time)] ??= [];
      sameDay.add(Measurement(
        id: 0,
        time: time,
        kind: MeasurementKind.weight,
        value: weight,
        unit: 'kg',
        source: source,
        key: '${time.toIso8601String()}/weight',
      ));
    }
    final answered = {
      if (eaten.isNotEmpty) ..._eatenKinds,
      if (moved.isNotEmpty) ..._movedKinds,
      if (weights.isNotEmpty) MeasurementKind.weight,
    };
    final knownMeasured = await days.measured();
    final knownEaten = await days.eaten();
    final today = dayOf(clock.now());

    FetchedDay synced(String day, {EatenDay? diary, String? content}) {
      final totals = {...?eaten[day], ...?moved[day]};
      final weighed = weights[day] ?? const [];
      return FetchedDay(
        day,
        kinds: {
          ...answered,
          if (diary != null) MeasurementKind.water,
        }.difference({
          if ((diary == null || diary.meals.isNotEmpty) &&
              totals[MeasurementKind.energy] == null)
            for (final kind in _eatenKinds)
              if (totals[kind] == null) kind,
          if (!moved.containsKey(day)) ..._movedKinds,
        }),
        measurements: [
          ...weighed,
          for (final MapEntry(key: kind, :value) in {
            ...totals,
            if (diary?.water case final water?) MeasurementKind.water: water,
          }.entries)
            Measurement(
              id: 0,
              time: DateTime.parse('${day}T12:00:00'),
              kind: kind,
              value: value,
              unit: kind.dayTotalUnit,
              source: source,
              key: '$day/${kind.dbName}',
            ),
        ],
        measured: contentOf([
          for (final kind in [..._eatenKinds, ..._movedKinds]) totals[kind],
          for (final it in weighed) ['${it.time}', it.value],
        ]),
        meals: diary?.meals ?? const [],
        eaten: content,
      );
    }

    final unchanged = <FetchedDay>[];
    final toRead = <(String, String)>[];
    for (final day in SplayTreeSet<String>((a, b) => b.compareTo(a))
      ..addAll([
        today,
        ...eaten.keys,
        ...moved.keys,
        ...weights.keys,
        if (eaten.isNotEmpty)
          for (final day in [...knownMeasured.keys, ...knownEaten.keys])
            if (day.compareTo(today) <= 0) day,
      ])) {
      final totals = eaten[day];
      final known = knownEaten[day];
      final content = contentOf([
        for (final kind in _eatenKinds)
          if (kind != MeasurementKind.energyGoal) totals?[kind],
        day != today,
      ]);
      final hasEaten = totals?[MeasurementKind.energy] != null;
      if (day == today || known != content && (hasEaten || known != null)) {
        toRead.add((day, content));
      } else {
        final it = synced(day);
        if (it.measured != knownMeasured[day]) unchanged.add(it);
      }
    }
    if (unchanged.isNotEmpty) await days.store(unchanged);

    final foods = await days.foods();
    final stored = {...foods.keys};
    var skippedDays = 0;
    var skippedInARow = 0;
    for (final (i, (day, content)) in toRead.indexed) {
      onProgress?.call(i, toRead.length);
      final EatenDay diary;
      try {
        diary = await this.day(tokens, day, foods, sieve);
      } on AppProblem catch (problem) {
        if (problem != AppProblem.nonsense && problem != AppProblem.failed ||
            ++skippedInARow == 3) {
          rethrow;
        }
        skippedDays++;
        continue;
      }
      skippedInARow = 0;
      await days.store(
        [synced(day, diary: diary, content: content)],
        foods: [
          for (final MapEntry(:key, value: food) in foods.entries)
            if (stored.add(key)) food,
        ],
      );
    }
    return (leftOut: sieve.leftOut, skippedDays: skippedDays);
  }

  Future<Map<String, Map<MeasurementKind, double>>> eaten(
          Tokens tokens, Sieve sieve) =>
      _days(tokens, '/user/consumed-items/nutrients-daily', sieve, (day) {
        final energy = sieve.positive(day['energy']);
        return {
          MeasurementKind.energy: energy,
          MeasurementKind.energyGoal: sieve.positive(day['energy_goal']),
          if (energy != null) ...{
            MeasurementKind.carbs: sieve.number(day['carb']),
            MeasurementKind.protein: sieve.number(day['protein']),
            MeasurementKind.fat: sieve.number(day['fat']),
          },
        };
      });

  Future<Map<String, Map<MeasurementKind, double>>> moved(
          Tokens tokens, Sieve sieve) =>
      _days(
          tokens,
          '/user/exercises/summary-daily',
          sieve,
          (day) => {
                MeasurementKind.steps: sieve.positive(day['steps']),
                MeasurementKind.activeEnergy: sieve.positive(day['energy']),
              });

  Future<List<({DateTime time, double weight})>> weights(
      Tokens tokens, Sieve sieve) async {
    final weights = <({DateTime time, double weight})>[];
    for (final day in await _daysOf(tokens, '/user/bodyvalues/weight', sieve)) {
      final time = sieve.time(day['date']);
      final weight = sieve.positive(day['value'], max: 1000);
      if (time != null && weight != null) {
        weights.add((time: time, weight: rounded(weight)));
      }
    }
    return weights;
  }

  Future<EatenDay> day(
      Tokens tokens, String day, Map<String, Food> foods, Sieve sieve) async {
    final [eaten, drunk] = await Future.wait([
      _get(tokens, '/user/consumed-items', query: {'date': day}),
      _get(tokens, '/user/water-intake', query: {'date': day}, optional: true),
    ]);
    final items = mapIn(eaten);
    if (!_collections.any(items.containsKey)) throw AppProblem.nonsense;
    final products = _entries(items['products'], 'product_id', sieve);
    final recipes = _entries(items['recipe_portions'], 'recipe_id', sieve);
    final typed = _entries(items['simple_products'], null, sieve);
    await _fetchFoods(
        tokens,
        foods,
        {
          for (final entry in products) _productKey(entry),
          for (final entry in recipes) _recipeKey(entry),
        },
        sieve);

    var number = 0;
    Meal meal(Map<String, Object?> entry, {String? food, Object? amount}) {
      number++;
      final known = foods[food];
      final eaten = sieve.number(amount);
      return Meal(
        day: day,
        time: wallTime(textIn(entry['date']) ?? ''),
        daytime: textIn(entry['daytime']) ?? '',
        food: food,
        name: known?.name ?? textIn(entry['name']),
        producer: known?.producer,
        amount: eaten,
        unit: known?.unit,
        serving: textIn(entry['serving']),
        servingQuantity: sieve.number(entry['serving_quantity']),
        nutrients: food == null
            ? timesEaten(nutrientsIn(entry['nutrients'], sieve), 1)
            : timesEaten(
                eaten == null ? const {} : known?.nutrients ?? const {},
                eaten ?? 0),
        source: _source,
        key: '$day/${textIn(entry['id']) ?? number}',
      );
    }

    return (
      meals: [
        for (final entry in products)
          meal(entry, food: _productKey(entry), amount: entry['amount']),
        for (final entry in recipes)
          meal(entry, food: _recipeKey(entry), amount: entry['portion_count']),
        for (final entry in typed) meal(entry),
      ],
      water:
          drunk == null ? null : sieve.positive(mapIn(drunk)['water_intake']),
    );
  }

  String _productKey(Map<String, Object?> entry) => '${entry['product_id']}';

  String _recipeKey(Map<String, Object?> entry) =>
      'recipe/${entry['recipe_id']}';

  Future<void> _fetchFoods(Tokens tokens, Map<String, Food> foods,
      Set<String> wanted, Sieve sieve) async {
    final missing = [...wanted.where((key) => !foods.containsKey(key))];
    for (var i = 0; i < missing.length; i += 6) {
      await Future.wait([
        for (final key in missing.skip(i).take(6))
          _food(tokens, key, sieve).then((food) {
            if (food != null) foods[key] = food;
          }),
      ]);
    }
  }

  Future<Food?> _food(Tokens tokens, String key, Sieve sieve) async {
    final isRecipe = key.startsWith('recipe/');
    final id = Uri.encodeComponent(key.replaceFirst('recipe/', ''));
    final answer = isRecipe
        ? await _get(tokens, '/recipes/$id', optional: true) ??
            await _get(tokens, '/user/recipes/$id', optional: true)
        : await _get(tokens, '/products/$id', optional: true);
    if (answer == null) return null;
    final food = mapIn(answer);
    final name = textIn(food['name']);
    if (name == null && food['nutrients'] is! Map) throw AppProblem.nonsense;
    return Food(
      source: _source,
      key: key,
      name: name,
      producer: textIn(food['producer']),
      unit: isRecipe ? 'portion' : textIn(food['base_unit']),
      nutrients: nutrientsIn(food['nutrients'], sieve),
    );
  }

  List<Map<String, Object?>> _entries(
      Object? items, String? idName, Sieve sieve) {
    final entries = [
      for (final item in listIn(items ?? const <Object?>[]))
        if (item is Map<String, Object?> &&
            (idName == null || textIn(item[idName]) != null))
          item,
    ];
    if (items is List) sieve.leftOut += items.length - entries.length;
    return entries;
  }

  Future<Map<String, Map<MeasurementKind, double>>> _days(
    Tokens tokens,
    String path,
    Sieve sieve,
    Map<MeasurementKind, double?> Function(Map<String, Object?> day) valuesOf,
  ) async {
    final days = <String, Map<MeasurementKind, double>>{};
    for (final item in await _daysOf(tokens, path, sieve)) {
      final day = sieve.day(item['date']);
      if (day == null) continue;
      days[day] = {
        for (final MapEntry(key: kind, :value) in valuesOf(item).entries)
          if (value != null) kind: rounded(value),
      };
    }
    return days;
  }

  Future<List<Map<String, Object?>>> _daysOf(
          Tokens tokens, String path, Sieve sieve) async =>
      _entries(
        listIn(await _get(tokens, path, query: {
          'start': tokens['since']!,
          'end': dayOf(clock.now()),
        })),
        null,
        sieve,
      );

  Future<Object?> _get(Tokens tokens, String path,
      {Map<String, String>? query, bool optional = false}) async {
    Future<Answer> ask(String token) => _client.ask(
          'GET',
          _address.replace(path: '/v9$path', queryParameters: query),
          headers: {'authorization': 'Bearer $token'},
        );

    final used = tokens['access']!;
    var answer = await ask(used);
    if (answer.status == 401) {
      if (tokens['access'] == used) {
        await (_renewing ??=
            _renew(tokens).whenComplete(() => _renewing = null));
      }
      answer = await ask(tokens['access']!);
      if (answer.status == 401) throw AppProblem.signedOut;
    }
    if (optional && answer.status == 404) return null;
    answer.check();
    return answer.json();
  }

  Future<void> _renew(Tokens tokens) async {
    final refresh = tokens['refresh'];
    if (refresh == null) throw AppProblem.signedOut;
    await tokens.renew(await _token(
      {'refresh_token': refresh, 'grant_type': 'refresh_token'},
      rejected: AppProblem.signedOut,
    ));
  }

  Future<Map<String, String>> _token(Map<String, String> grant,
      {required AppProblem rejected}) async {
    final answer = await _client.ask(
      'POST',
      _address.replace(path: '/v9/oauth/token'),
      json: {
        'client_id': _clientId,
        'client_secret': _clientSecret,
        ...grant,
      },
    );
    if (answer.status == 400 || answer.status == 401) throw rejected;
    answer.check();
    return switch (answer.json()) {
      {'access_token': final String access} && final Map<String, Object?> token
          when _printable.hasMatch(access) =>
        {
          'access': access,
          if (token['refresh_token'] case final String refresh
              when refresh.isNotEmpty)
            'refresh': refresh,
        },
      _ => throw AppProblem.nonsense,
    };
  }
}
