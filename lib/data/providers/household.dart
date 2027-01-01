import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:mona/controllers/stock.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/stocked.dart';
import 'package:mona/data/providers/personal_diary.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/file_store.dart';
import 'package:mona/services/people_store.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent claude-opus-5-6
class Household extends ChangeNotifier {
  final Database _db;
  final PeopleStore _store;
  final PersonalDiary Function(PreferencesService preferences) _diaryWith;
  final Map<int, PersonalDiary> _diaries = {};
  final Map<PersonalDiary, VoidCallback> _listeners = {};
  final Map<PersonalDiary, int> _ownReloads = {};
  List<Person> _people = const [];
  int _shown = yourself;
  bool _showsEverybody = false;
  Future<void> _sharing = Future.value();
  Future<void> _lastTurn = Future.value();

  Household._(this._db, this._diaryWith) : _store = PeopleStore(_db);

  static Future<Household> open(
    PreferencesService yours, {
    Database? db,
    PersonalDiary Function(PreferencesService preferences) diaryWith =
        PersonalDiary.new,
  }) async {
    final household = Household._(
      db ?? await AppDatabase.getInstance().database,
      diaryWith,
    );
    household._add(diaryWith(yours));
    await household._readPeople();
    return household;
  }

  List<Person> get people => _people;

  List<Person> get present => [
        for (final person in _people)
          if (!person.isArchived) person,
      ];

  List<Person> get archived => [
        for (final person in _people)
          if (person.isArchived) person,
      ];

  bool get hasOthers => _diaries.length > 1;

  Person? personOf(int id) => _people.firstWhereOrNull((it) => it.id == id);

  List<PersonalDiary> get diaries => [
        for (final person in present)
          if (_diaries[person.id] case final diary?) diary,
      ];

  PersonalDiary? diaryOf(int person) => _diaries[person];

  PersonalDiary get yours => _diaries[yourself]!;

  PersonalDiary get shown => _diaries[_shown]!;

  Person get shownPerson => personOf(_shown)!;

  bool get showsEverybody => _showsEverybody && hasOthers;

  PersonalDiary? diaryOfSchedule(int id) => diaries
      .firstWhereOrNull((it) => it.schedules.getScheduleById(id) != null);

  PersonalDiary? diaryOfSupply(int id) => [shown, ...diaries]
      .firstWhereOrNull((it) => it.supplies.stock.any((part) => part.id == id));

  void show(int person, {bool withEverybody = false}) {
    if (!_diaries.containsKey(person)) return;
    final isOther = person != _shown;
    if (!isOther && withEverybody == _showsEverybody) return;
    _shown = person;
    _showsEverybody = withEverybody;
    if (isOther) shown.preferences.applyDayStart();
    notifyListeners();
  }

  List<StockNotice> supplyNotices() => yours.preferences.inOwnDay(
        () => stockNotices(
          {
            for (final diary in diaries)
              for (final part in diary.supplies.stock)
                (part.holder, part.id): part,
          }.values,
          yours.histories,
          yours.preferences.stockLimits,
          others: {
            for (final diary in diaries)
              if (diary.person != yourself) diary.person: diary.histories,
          },
        ),
      );

  Future<int> add(
    String name, {
    Set<int> schedules = const {},
    Set<int> supplies = const {},
  }) async {
    final id = await _store.add(name, schedules: schedules, supplies: supplies);
    await reload();
    return id;
  }

  Future<void> rename(int person, String name) async {
    await _store.rename(person, name);
    await _readPeople();
  }

  Future<HandOver> handOverOf(Set<int> schedules) =>
      _store.handOverOf(schedules);

  Future<void> handOver(
    Set<int> schedules,
    Set<int> supplies, {
    required int to,
  }) async {
    await _store.handOver(schedules, supplies, to: to);
    await reload();
  }

  Future<Set<int>> usersOf(int supplyId) => _store.usersOf(supplyId);

  Future<void> keep(Stocked part, {required int? person}) async {
    await _store.keep(part, person: person);
    await reload();
  }

  Future<Belongings> belongingsOf(int person) => _store.belongingsOf(person);

  Future<void> archive(int person) async {
    await _store.archive(person);
    await _readPeople();
  }

  Future<void> restore(int person) async {
    await _store.restore(person);
    await _readPeople();
  }

  Future<void> delete(int person) async {
    await _store.delete(person);
    await reload();
    await (await FileStore.open(_db)).sweep();
  }

  Future<void> reload() async {
    await yours.preferences.reload();
    await _readPeople();
    shown.preferences.applyDayStart();
    for (final diary in diaries) {
      _expectReload(diary);
    }
    await Future.wait([for (final diary in diaries) diary.reload()]);
  }

  Future<void> settled() async {
    for (final diary in diaries) {
      await diary.whenLoaded();
    }
    await _sharing;
  }

  Future<T> inTurn<T>(Future<T> Function() change) {
    final result = _lastTurn.then((_) => settled()).then((_) => change());
    _lastTurn = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _readPeople() async {
    final people = await _store.people();
    final present = {
      for (final person in people)
        if (!person.isArchived) person.id,
    };
    final added = [
      for (final person in present)
        if (!_diaries.containsKey(person))
          _add(_diaryWith(yours.preferences.of(person))),
    ];
    for (final diary in added) {
      await diary.whenLoaded();
    }
    final gone = [
      for (final diary in _diaries.values)
        if (!present.contains(diary.person)) diary,
    ];
    _people = people;
    for (final diary in gone) {
      _diaries.remove(diary.person);
    }
    if (!_diaries.containsKey(_shown)) {
      _shown = yourself;
      shown.preferences.applyDayStart();
    }
    if (!hasOthers) _showsEverybody = false;
    notifyListeners();
    for (final diary in gone) {
      diary.supplies.removeListener(_listeners.remove(diary)!);
      _ownReloads.remove(diary);
    }
  }

  PersonalDiary _add(PersonalDiary diary) {
    _diaries[diary.person] = diary;
    _ownReloads[diary] = diary.supplies.isLoading ? 1 : 0;
    final listener = _listeners[diary] = () => _share(diary);
    diary.supplies.addListener(listener);
    return diary;
  }

  void _expectReload(PersonalDiary diary) =>
      _ownReloads[diary] = (_ownReloads[diary] ?? 0) + 1;

  void _share(PersonalDiary changed) {
    final expected = _ownReloads[changed] ?? 0;
    if (expected > 0) {
      _ownReloads[changed] = expected - 1;
      return;
    }
    final others = [
      for (final diary in _diaries.values)
        if (diary != changed) diary,
    ];
    if (others.isEmpty) return;
    for (final diary in others) {
      _expectReload(diary);
    }
    _sharing = Future.wait([
      _sharing,
      for (final diary in others) ...[
        diary.supplies.fetchItems(),
        diary.intakes.fetchIntakes(),
      ],
    ]);
  }
}
