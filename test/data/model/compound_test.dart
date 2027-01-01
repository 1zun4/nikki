import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../diary.dart';
import '../../fixtures.dart';

/// @agent gemini-4-neon
void main() {
  group('dose unit conversions', () {
    test('mg and µg convert by exactly 1000 without floating point error', () {
      final stored = toStoredDose(
        Decimal.parse('500'),
        from: DoseUnit.ug,
        storedMassUnit: 'mg',
        compoundKey: 'vitamin b12',
      );
      expect(stored, Decimal.parse('0.5'));
      expect(stored, isNot(Decimal.parse('500')));
      expect(stored, isNot(Decimal.parse('500000')));

      final shown = fromStoredDose(
        stored,
        storedMassUnit: 'mg',
        to: DoseUnit.ug,
        compoundKey: 'vitamin b12',
      );
      expect(shown, Decimal.parse('500'));
    });

    test('vitamin D3 IU converts by 0.025 µg/IU (40 IU/µg) exactly', () {
      final stored = toStoredDose(
        Decimal.parse('2000'),
        from: DoseUnit.iu,
        storedMassUnit: 'mg',
        compoundKey: 'vitamin d3',
      );
      expect(stored, Decimal.parse('0.05'));
      expect(
        fromStoredDose(
          stored,
          storedMassUnit: 'mg',
          to: DoseUnit.ug,
          compoundKey: 'vitamin d3',
        ),
        Decimal.parse('50'),
      );
      expect(
        fromStoredDose(
          stored,
          storedMassUnit: 'mg',
          to: DoseUnit.iu,
          compoundKey: 'vitamin d3',
        ),
        Decimal.parse('2000'),
      );
    });

    test('IU conversion is only offered and allowed for vitamin D', () {
      expect(convertibleUnitsFor('vitamin d3', 'mg'),
          [DoseUnit.mg, DoseUnit.ug, DoseUnit.iu]);
      expect(
          convertibleUnitsFor('vitamin a', 'mg'), [DoseUnit.mg, DoseUnit.ug]);
      expect(
          convertibleUnitsFor('vitamin e', 'mg'), [DoseUnit.mg, DoseUnit.ug]);
      expect(
        () => toStoredDose(
          Decimal.parse('1000'),
          from: DoseUnit.iu,
          storedMassUnit: 'mg',
          compoundKey: 'vitamin a',
        ),
        throwsArgumentError,
      );
      expect(
        () => toStoredDose(
          Decimal.parse('400'),
          from: DoseUnit.iu,
          storedMassUnit: 'mg',
          compoundKey: 'vitamin e',
        ),
        throwsArgumentError,
      );
    });

    test('rows whose unit is not mg are shown verbatim and never converted',
        () {
      for (final rawUnit in ['µg', 'IU', 'pieces', 'g', 'mL']) {
        final molecule = Molecule(name: 'CustomThing', massUnit: rawUnit);
        expect(molecule.isConvertibleMass, isFalse);
        expect(molecule.displayDoseUnit(), isNull);
        expect(
          molecule.toDisplayAmount(Decimal.parse('25'), DosingBasis.mass),
          Decimal.parse('25'),
        );
        expect(
          molecule.toStoredAmount(Decimal.parse('25'), DosingBasis.mass),
          Decimal.parse('25'),
        );
        expect(
          fromStoredDose(
            Decimal.parse('25'),
            storedMassUnit: rawUnit,
            to: DoseUnit.ug,
            compoundKey: 'customthing',
          ),
          Decimal.parse('25'),
        );
      }

      const pieces = Molecule(name: 'A-Z', massUnit: 'pieces');
      expect(pieces.localizedAmount(Decimal.one, DosingBasis.mass), '1 piece');
      expect(pieces.localizedAmount(Decimal.parse('2'), DosingBasis.mass),
          '2 pieces');
    });

    test('matches syringe draw examples without a 1000x slip', () {
      final peptide = const Molecule(name: 'BPC-157', massUnit: 'mg');

      final vial10 = MedicationSupplyItem(
        name: '10 mg in 2.5 mL',
        totalDose: Decimal.parse('10'),
        dosePerUnit: Decimal.parse('4'),
        molecule: peptide,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      );
      final dose1mgFromUg = toStoredDose(
        Decimal.parse('1000'),
        from: DoseUnit.ug,
        storedMassUnit: 'mg',
        compoundKey: 'bpc-157',
      );
      expect(vial10.getAmount(dose1mgFromUg), Decimal.parse('0.25'));

      final vial80 = MedicationSupplyItem(
        name: '80 mg in 4 mL',
        totalDose: Decimal.parse('80'),
        dosePerUnit: Decimal.parse('20'),
        molecule: peptide,
        administrationRoute: AdministrationRoute.injection,
        dosingBasis: DosingBasis.mass,
      );
      final dose4mgFromUg = toStoredDose(
        Decimal.parse('4000'),
        from: DoseUnit.ug,
        storedMassUnit: 'mg',
        compoundKey: 'bpc-157',
      );
      expect(vial80.getAmount(dose4mgFromUg), Decimal.parse('0.2'));
    });

    test('refuses converting pieces to mg', () {
      expect(
        () => toStoredDose(
          Decimal.one,
          from: DoseUnit.pieces,
          storedMassUnit: 'mg',
          compoundKey: 'vitamin d3',
        ),
        throwsArgumentError,
      );
    });
  });

  group('compound parts, store and invariants', () {
    test('round-trips a multi-nutrient A-Z tablet through DB map', () {
      final tablet = Compound(
        id: 42,
        name: 'Daily A-Z',
        synonyms: const ['A-Z'],
        rawUnit: 'pieces',
        displayUnit: DoseUnit.pieces,
        parts: [
          CompoundPart(
            compound: 'vitamin d3',
            amount: Decimal.parse('0.02'),
            rawUnit: 'mg',
            displayUnit: DoseUnit.ug,
          ),
          CompoundPart(
            compound: 'iron',
            amount: Decimal.parse('14'),
            rawUnit: 'mg',
            displayUnit: DoseUnit.mg,
          ),
          CompoundPart(
            compound: 'biotin',
            amount: Decimal.parse('0.05'),
            rawUnit: 'mg',
            displayUnit: DoseUnit.ug,
          ),
        ],
        halfLifeHours: Decimal.parse('12'),
        notes: 'One tablet',
      );

      final restored = Compound.fromDbMap(tablet.toDbMap());

      expect(restored.id, 42);
      expect(restored.name, 'Daily A-Z');
      expect(restored.key, 'daily a-z');
      expect(restored.rawUnit, 'pieces');
      expect(restored.parts, tablet.parts);
      expect(restored.parts.first.displayAmount, Decimal.parse('20'));
      expect(restored.countsAsMultivitamin, isTrue);
      expect(
        restored.containedCompounds,
        {'daily a-z', 'vitamin d3', 'iron', 'biotin', 'multivitamin'},
      );
      expect(restored.halfLifeHours, Decimal.parse('12'));
      expect(restored.notes, 'One tablet');
    });

    test('countsAsMultivitamin requires at least 2 EU Annex XIII ingredients',
        () {
      final oneNutrient = Compound(
        name: 'D3 + Omega',
        rawUnit: 'pieces',
        parts: [
          CompoundPart(compound: 'vitamin d3', amount: Decimal.parse('0.025')),
          CompoundPart(compound: 'omega-3', amount: Decimal.parse('1000')),
        ],
      );
      final twoNutrients = Compound(
        name: 'D3 + K1',
        rawUnit: 'pieces',
        parts: [
          CompoundPart(compound: 'vitamin d3', amount: Decimal.parse('0.025')),
          CompoundPart(compound: 'vitamin k1', amount: Decimal.parse('0.075')),
        ],
      );
      expect(oneNutrient.countsAsMultivitamin, isFalse);
      expect(twoNutrients.countsAsMultivitamin, isTrue);
    });

    test('rejects self-reference and tablet-inside-tablet parts', () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();

      final tablet = Compound(
        name: 'MixA',
        rawUnit: 'pieces',
        parts: [CompoundPart(compound: 'iron', amount: Decimal.parse('14'))],
      );
      await store.save(tablet);

      final selfRef = Compound(
        name: 'Selfy',
        rawUnit: 'pieces',
        parts: [CompoundPart(compound: 'Selfy', amount: Decimal.one)],
      );
      await expectLater(() => store.save(selfRef), throwsArgumentError);

      final nested = Compound(
        name: 'MixB',
        rawUnit: 'pieces',
        parts: [CompoundPart(compound: 'MixA', amount: Decimal.one)],
      );
      await expectLater(() => store.save(nested), throwsArgumentError);
    });

    test('renaming keeps immutable key, moleculeName, unit and parts',
        () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();

      final original = Compound(
        name: 'House Mix',
        rawUnit: 'pieces',
        parts: [CompoundPart(compound: 'iron', amount: Decimal.parse('14'))],
      );
      await store.save(original);

      final renamed = original.copyWith(name: 'Morning Mix');
      await store.save(renamed);

      final loaded = store.byKey('house mix');
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Morning Mix');
      expect(loaded.key, 'house mix');
      expect(loaded.moleculeName, 'House Mix');
      expect(loaded.toMolecule().name, 'House Mix');
      expect(loaded.parts, hasLength(1));
      expect(store.byDisplayName('Morning Mix')?.key, 'house mix');
    });

    test('catalogue override stores only displayUnit, keeping catalogue fields',
        () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();

      await store.save(
        CompoundCatalogue.byName('vitamin d3')!
            .copyWith(displayUnit: DoseUnit.ug),
      );
      final merged =
          store.allCompounds.firstWhere((c) => c.key == 'vitamin d3');
      expect(merged.displayUnit, DoseUnit.ug);
      expect(merged.displaySynonymEn, 'Cholecalciferol');
      expect(merged.displaySynonymDe, 'Colecalciferol');
      expect(merged.synonyms, contains('Colecalciferol'));
    });

    test('an ingredient of a tablet is in use', () async {
      final store = CompoundStore(await AppDatabase.getInstance().database);
      await store.load();
      await store.save(Compound(name: 'Lutein', rawUnit: 'mg'));
      expect(await store.isInUse('lutein'), isFalse);

      await store.save(Compound(
        name: 'Eye tablet',
        rawUnit: 'pieces',
        parts: [
          CompoundPart(
            compound: 'lutein',
            amount: Decimal.fromInt(10),
            rawUnit: 'mg',
          ),
        ],
      ));
      expect(await store.isInUse('lutein'), isTrue);
    });

    CompoundPart blendPart(String name, String amount, {String unit = 'mg'}) =>
        CompoundPart(
            compound: name, amount: Decimal.parse(amount), rawUnit: unit);

    Compound repair(List<CompoundPart> parts, {String unit = 'mg'}) =>
        Compound(name: 'Repair Mix', rawUnit: unit, parts: parts);

    test('a blend is no tablet and knows its shares once all are typed', () {
      final typed = repair([blendPart('kpv', '10'), blendPart('bpc-157', '5')]);
      expect((typed.isBlend, typed.isTablet, typed.knowsShares),
          (true, false, true));
      final open = repair([blendPart('kpv', '10'), blendPart('bpc-157', '0')]);
      expect((open.isBlend, open.knowsShares), (true, false));
      expect(open.lacksSharesOf(typed.parts), isTrue);
      expect(open.lacksSharesOf(open.parts), isFalse);
      expect(open.lacksSharesOf([typed.parts.first]), isFalse);
      expect(typed.lacksSharesOf(typed.parts), isFalse);
      final vitamins =
          repair([blendPart('iron', '10'), blendPart('zinc', '5')]);
      expect(vitamins.countsAsMultivitamin, isFalse);
    });

    test('a saved blend is read again with its shares', () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store
          .save(repair([blendPart('kpv', '10'), blendPart('bpc-157', '2.5')]));
      final again = CompoundStore(db);
      await again.load();
      final read = again.byKey('repair mix')!;
      expect((read.isBlend, read.isCustom), (true, true));
      expect([for (final part in read.parts) '${part.amount}'], ['10', '2.5']);
      expect(await again.isInUse('kpv'), isTrue);
    });

    test('a blend holds neither itself, a blend, nor another unit', () async {
      final store = CompoundStore(await AppDatabase.getInstance().database);
      await store.load();
      for (final wrong in [
        blendPart('repair mix', '1'),
        blendPart('klow', '1'),
        blendPart('hcg', '1', unit: 'IU'),
      ]) {
        await expectLater(store.save(repair([blendPart('kpv', '1'), wrong])),
            throwsArgumentError,
            reason: wrong.compound);
      }
      expect(store.byKey('repair mix'), isNull);
    });

    test('an imported blend comes whole or not at all', () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();
      Future<List<String>> after(List<CompoundPart> parts) async {
        final batch = db.batch();
        store.batchSaveBlends(batch, [
          (
            molecule: const Molecule(name: 'Repair Mix', massUnit: 'mg'),
            parts: parts,
          ),
        ]);
        await batch.commit();
        await store.load();
        return [
          for (final part in store.byKey('repair mix')?.parts ?? const [])
            part.normalizedCompound,
        ];
      }

      for (final wrong in [
        [blendPart('kpv', '1')],
        [blendPart('kpv', '1'), blendPart('bpc-157', '0')],
        [blendPart('kpv', '1'), blendPart('hcg', '1', unit: 'IU')],
        [blendPart('kpv', '1'), blendPart('repair mix', '1')],
        [blendPart('kpv', '1'), blendPart('klow', '1')],
      ]) {
        expect(await after(wrong), isEmpty, reason: wrong.last.compound);
      }
      expect(await after([blendPart('kpv', '1'), blendPart('bpc-157', '2')]),
          ['kpv', 'bpc-157']);
    });

    test('blends of the catalogue bring their parts, the amounts are typed',
        () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();
      for (final (key, parts) in [
        ('klow', ['bpc-157', 'tb-500', 'ghk-cu', 'kpv']),
        ('wolverine blend', ['bpc-157', 'tb-500']),
        ('cagrisema', ['cagrilintide', 'semaglutide']),
      ]) {
        final blend = store.byKey(key)!;
        expect(
            [for (final part in blend.parts) part.normalizedCompound], parts);
        expect((blend.isBlend, blend.knowsShares), (true, false));
        expect(CompoundCatalogue.partsOf(blend), containsAll(parts));
      }
      await store.save(store.byKey('wolverine blend')!.copyWith(parts: [
        blendPart('tb-500', '3'),
        blendPart('bpc-157', '7'),
        blendPart('kpv', '9'),
      ]));
      final again = CompoundStore(db);
      await again.load();
      final read = again.byKey('wolverine blend')!;
      expect(read.isCustom, isFalse);
      expect([for (final it in read.parts) (it.compound, '${it.amount}')],
          [('bpc-157', '7'), ('tb-500', '3')]);
    });

    test('a compound in a vial or in the parts of one is in use', () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();
      expect(await store.isInUse('repair mix'), isFalse);
      expect(await store.isInUse('selank'), isFalse);
      await db.insert('nikki_vials', {
        'id': 71,
        'stage': 'powder',
        'name': 'Spare',
        'molecule': '{"name":"Repair Mix","massUnit":"mg"}',
        'amount': '12',
        'parts': jsonEncode([blendPart('Selank', '12').toMap()]),
      });
      expect(await store.isInUse('repair mix'), isTrue);
      expect(await store.isInUse('selank'), isTrue);
      expect(await store.isInUse('semax'), isFalse);
    });

    test('isInUse queries database across all persons in the household',
        () async {
      final db = await AppDatabase.getInstance().database;
      final store = CompoundStore(db);
      await store.load();

      final custom = Compound(name: 'SamsPeptide', rawUnit: 'mg');
      await store.save(custom);

      expect(await store.isInUse(custom.key), isFalse);

      await db.insert('nikki_people', {'id': 7, 'name': 'Sam'});
      final savedPerson = selectedPerson;
      addTearDown(() => selectedPerson = savedPerson);

      selectedPerson = 7;
      final repo = Repository<MedicationSchedule>(
        db: db,
        tableName: 'medication_schedules',
        toMap: (s) => s.toMap(),
        fromMap: (m) =>
            MedicationScheduleMapper.fromMap(Map<String, dynamic>.from(m)),
      );
      await repo.insert(
        aMedicationSchedule(id: 500).copyWith(molecule: custom.toMolecule()),
      );

      selectedPerson = yourself;
      expect(await store.isInUse(custom.key), isTrue);
    });

    test(
        'migrateLegacy imports valid custom_molecules items and preserves setting on malformed item',
        () async {
      final db = await AppDatabase.getInstance().database;
      await db.insert('nikki_settings', {
        'id': 99,
        'person': 0,
        'key': 'custom_molecules',
        'value': jsonEncode([
          {'name': 'GoodOne', 'massUnit': 'mg'},
          {'bad': 123},
        ]),
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = CompoundStore(db);
      await store.load();
      await store.migrateLegacy(prefs);

      expect(store.byKey('goodone'), isNotNull);
      final remaining = await db.query(
        'nikki_settings',
        where: 'key = ?',
        whereArgs: ['custom_molecules'],
      );
      expect(jsonDecode(remaining.single['value'] as String), [
        {'bad': 123},
      ]);

      await store.delete('goodone');
      await store.migrateLegacy(prefs);
      expect(store.byKey('goodone'), isNull);
    });
  });

  group('compound catalogue', () {
    test('contains every compound named in assets/facts', () {
      final files = Directory('assets/facts')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'));
      final referenced = <String>{};
      for (final file in files) {
        final topic = FactTopicMapper.fromJson(file.readAsStringSync());
        for (final fact in topic.facts) {
          referenced.addAll(fact.compounds);
          referenced.addAll(fact.alongside);
        }
      }
      referenced.remove(swallowedAlongsideTag);

      expect(referenced, isNotEmpty);
      final synonyms = {
        for (final compound in CompoundCatalogue.all)
          for (final synonym in compound.synonyms) synonym.toLowerCase(),
      };
      final missing = referenced.where((name) =>
          !CompoundCatalogue.contains(name) && !synonyms.contains(name));
      expect(missing, isEmpty, reason: 'Missing from catalogue: $missing');
    });

    test(
        'includes all 27 EU Annex XIII nutrients in order, 83 library names and IU units for HCG/Insulin/Somatropin',
        () {
      expect(CompoundCatalogue.euAnnexXiiiOrder, hasLength(27));
      expect(CompoundCatalogue.euAnnexXiiiOrder.first.compoundKey, 'vitamin a');
      expect(CompoundCatalogue.euAnnexXiiiOrder.last.compoundKey, 'iodine');
      for (final row in CompoundCatalogue.euAnnexXiiiOrder) {
        expect(
          CompoundCatalogue.contains(row.compoundKey),
          isTrue,
          reason: 'Missing EU nutrient ${row.compoundKey}',
        );
      }
      expect(CompoundCatalogue.library, hasLength(83));
      expect(
        CompoundCatalogue.all.map((c) => c.key).toSet().length,
        CompoundCatalogue.all.length,
      );
      expect(CompoundCatalogue.byName('vitamin d3')!.displayUnit, DoseUnit.iu);
      expect(CompoundCatalogue.byName('hcg')!.rawUnit, 'IU');
      expect(CompoundCatalogue.byName('insulin')!.rawUnit, 'IU');
      expect(CompoundCatalogue.byName('somatropin')!.rawUnit, 'IU');
    });
  });
}
