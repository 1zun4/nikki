import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/services/compound_store.dart';

import '../../fixtures.dart';

/// @agent gemini-4-neon
void main() {
  group('dose unit conversions', () {
    test('mg and µg convert by exactly 1000 without floating point error', () {
      final stored = toStoredDose(
        Decimal.parse('500'),
        from: DoseUnit.ug,
        stored: DoseUnit.mg,
      );
      expect(stored, Decimal.parse('0.5'));
      expect(stored, isNot(Decimal.parse('500')));
      expect(stored, isNot(Decimal.parse('500000')));

      final shown = fromStoredDose(
        stored,
        stored: DoseUnit.mg,
        to: DoseUnit.ug,
      );
      expect(shown, Decimal.parse('500'));
    });

    test('vitamin D3 IU converts by 0.025 µg/IU (40 IU/µg)', () {
      final stored = toStoredDose(
        Decimal.parse('2000'),
        from: DoseUnit.iu,
        stored: DoseUnit.mg,
        iuForm: IuForm.vitaminD,
      );
      expect(stored, Decimal.parse('0.05'));
      expect(
        fromStoredDose(
          stored,
          stored: DoseUnit.mg,
          to: DoseUnit.ug,
        ),
        Decimal.parse('50'),
      );
      expect(
        fromStoredDose(
          stored,
          stored: DoseUnit.mg,
          to: DoseUnit.iu,
          iuForm: IuForm.vitaminD,
        ),
        Decimal.parse('2000'),
      );
    });

    test('vitamin A requires choosing a form and applies distinct factors', () {
      expect(
        () => toStoredDose(
          Decimal.parse('1000'),
          from: DoseUnit.iu,
          stored: DoseUnit.mg,
        ),
        throwsArgumentError,
      );
      expect(iuFormsFor('vitamin a'), hasLength(2));

      final retinolMg = toStoredDose(
        Decimal.parse('1000'),
        from: DoseUnit.iu,
        stored: DoseUnit.mg,
        iuForm: IuForm.vitaminARetinol,
      );
      expect(retinolMg, Decimal.parse('0.3'));

      final dietaryMg = toStoredDose(
        Decimal.parse('1000'),
        from: DoseUnit.iu,
        stored: DoseUnit.mg,
        iuForm: IuForm.vitaminADietaryBetaCarotene,
      );
      expect(dietaryMg, Decimal.parse('0.05'));
    });

    test('vitamin E requires choosing natural vs synthetic form', () {
      expect(iuFormsFor('vitamin e'), hasLength(2));
      expect(
        () => toStoredDose(
          Decimal.parse('400'),
          from: DoseUnit.iu,
          stored: DoseUnit.mg,
        ),
        throwsArgumentError,
      );

      final naturalMg = toStoredDose(
        Decimal.parse('400'),
        from: DoseUnit.iu,
        stored: DoseUnit.mg,
        iuForm: IuForm.vitaminENatural,
      );
      expect(naturalMg, Decimal.parse('268'));

      final syntheticMg = toStoredDose(
        Decimal.parse('400'),
        from: DoseUnit.iu,
        stored: DoseUnit.mg,
        iuForm: IuForm.vitaminESynthetic,
      );
      expect(syntheticMg, Decimal.parse('180'));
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
        stored: DoseUnit.mg,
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
        stored: DoseUnit.mg,
      );
      expect(vial80.getAmount(dose4mgFromUg), Decimal.parse('0.2'));
    });

    test('refuses impossible conversions for pieces or IU-only compounds', () {
      expect(
        () => toStoredDose(
          Decimal.one,
          from: DoseUnit.pieces,
          stored: DoseUnit.mg,
        ),
        throwsArgumentError,
      );
      expect(
        () => toStoredDose(
          Decimal.one,
          from: DoseUnit.ug,
          stored: DoseUnit.iu,
        ),
        throwsArgumentError,
      );
    });
  });

  group('compound parts and serialization', () {
    test('round-trips a multi-nutrient A-Z tablet through DB map', () {
      final tablet = Compound(
        id: 42,
        name: 'Daily A-Z',
        synonyms: const ['A-Z'],
        storedUnit: DoseUnit.pieces,
        displayUnit: DoseUnit.pieces,
        parts: [
          CompoundPart(
            compound: 'vitamin d3',
            amount: Decimal.parse('0.02'),
            storedUnit: DoseUnit.mg,
            displayUnit: DoseUnit.ug,
          ),
          CompoundPart(
            compound: 'iron',
            amount: Decimal.parse('14'),
            storedUnit: DoseUnit.mg,
            displayUnit: DoseUnit.mg,
          ),
          CompoundPart(
            compound: 'biotin',
            amount: Decimal.parse('0.05'),
            storedUnit: DoseUnit.mg,
            displayUnit: DoseUnit.ug,
          ),
        ],
        halfLifeHours: Decimal.parse('12'),
        notes: 'One tablet',
      );

      final restored = Compound.fromDbMap(tablet.toDbMap());

      expect(restored.id, 42);
      expect(restored.name, 'Daily A-Z');
      expect(restored.storedUnit, DoseUnit.pieces);
      expect(restored.parts, tablet.parts);
      expect(restored.parts.first.displayAmount, Decimal.parse('20'));
      expect(
        restored.containedCompounds,
        {'daily a-z', 'vitamin d3', 'iron', 'biotin'},
      );
      expect(restored.halfLifeHours, Decimal.parse('12'));
      expect(restored.notes, 'One tablet');
    });

    test('isCompoundInUse detects schedules, intakes, supplies and parts', () {
      final custom = const Molecule(name: 'Copper', massUnit: 'mg');
      final tablet = Compound(
        name: 'A-Z',
        storedUnit: DoseUnit.pieces,
        parts: [CompoundPart(compound: 'Copper', amount: Decimal.one)],
      );

      expect(
        isCompoundInUse(
          'copper',
          schedules: const [],
          intakes: const [],
          supplies: const [],
          compounds: const [],
        ),
        isFalse,
      );
      expect(
        isCompoundInUse(
          'copper',
          schedules: [aMedicationSchedule().copyWith(molecule: custom)],
          intakes: const [],
          supplies: const [],
          compounds: const [],
        ),
        isTrue,
      );
      expect(
        isCompoundInUse(
          'copper',
          schedules: const [],
          intakes: [aMedicationIntake().copyWith(molecule: custom)],
          supplies: const [],
          compounds: const [],
        ),
        isTrue,
      );
      expect(
        isCompoundInUse(
          'copper',
          schedules: const [],
          intakes: const [],
          supplies: [aMedicationSupplyItem(molecule: custom)],
          compounds: const [],
        ),
        isTrue,
      );
      expect(
        isCompoundInUse(
          'copper',
          schedules: const [],
          intakes: const [],
          supplies: const [],
          compounds: [tablet],
        ),
        isTrue,
      );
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

      expect(referenced, isNotEmpty);
      final missing =
          referenced.where((name) => !CompoundCatalogue.contains(name));
      expect(missing, isEmpty, reason: 'Missing from catalogue: $missing');
    });

    test('includes all 79 library names and leaves out B6 and copper', () {
      expect(CompoundCatalogue.library, hasLength(79));
      expect(
        CompoundCatalogue.all.map((c) => c.normalizedName).toSet().length,
        CompoundCatalogue.all.length,
      );
      expect(CompoundCatalogue.contains('vitamin b6'), isFalse);
      expect(CompoundCatalogue.contains('copper'), isFalse);
    });
  });
}
