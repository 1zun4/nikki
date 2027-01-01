import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/calculator/elimination.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:rational/rational.dart';

const plannedDays = 365;

/// @agent claude-opus-5-6
typedef CurveKey = ({
  String compound,
  String unit,
  AdministrationRoute route,
  bool isIntravenous,
});

/// @agent claude-opus-5-6
class CompoundCurve {
  final Molecule molecule;
  final AdministrationRoute route;
  final bool isIntravenous;
  final HalfLife? halfLife;
  final Fact? source;
  final List<AmountAt> taken;
  final List<AmountAt> planned;

  const CompoundCurve({
    required this.molecule,
    required this.route,
    this.isIntravenous = false,
    this.halfLife,
    this.source,
    required this.taken,
    this.planned = const [],
  });

  CurveKey get key => _keyOf(molecule, route, isIntravenous);

  AmountAt? lastDoseAt(DateTime now) =>
      taken.lastWhereOrNull((dose) => !dose.time.isAfter(now));

  List<AmountAt> dosesFrom(DateTime now) => [
        ...taken,
        for (final dose in planned)
          if (dose.time.isAfter(now)) dose,
      ];
}

CurveKey _keyOf(
  Molecule molecule,
  AdministrationRoute route,
  bool isIntravenous,
) =>
    (
      compound: molecule.normalizedName,
      unit: molecule.massUnit,
      route: route,
      isIntravenous: isIntravenous,
    );

bool _isEstradiol(Molecule molecule) =>
    molecule.normalizedName == KnownMolecules.estradiol.normalizedName;

/// @agent claude-opus-5-6
bool hasCompoundCurve(MedicationIntake intake) =>
    intake.isTaken &&
    intake.dosingBasis == DosingBasis.mass &&
    intake.administrationRoute != AdministrationRoute.patch &&
    intake.takenDose > Decimal.zero &&
    !_isEstradiol(intake.molecule);

/// @agent claude-opus-5-6
List<CompoundCurve> compoundCurves({
  required Iterable<MedicationIntake> intakes,
  required SupplyItemProvider supplies,
  required Iterable<MedicationSchedule> schedules,
  required Regimen Function(MedicationSchedule schedule) regimenOf,
  required Compound? Function(Molecule molecule) compoundFor,
  required Iterable<Fact> facts,
}) {
  final sorted = intakes
      .where(hasCompoundCurve)
      .sortedByCompare((it) => it.takenDateTime!, (a, b) => a.compareTo(b));
  final blends = _blendsOfDoses(supplies);
  final taken = <CurveKey, (Molecule, List<AmountAt>)>{};
  for (final intake in sorted) {
    for (final (molecule, amount) in _contentsOf(
      intake.molecule,
      intake.takenDose,
      blends[intake.id] ?? const [],
      compoundFor,
    )) {
      taken
          .putIfAbsent(
            _keyOf(molecule, intake.administrationRoute, intake.isIntravenous),
            () => (molecule, []),
          )
          .$2
          .add((time: intake.takenDateTime!, amount: amount.toDouble()));
    }
  }
  if (taken.isEmpty) return const [];

  final planned = <CurveKey, List<AmountAt>>{};
  final bySchedule = intakes.groupListsBy((it) => it.scheduleId);
  final today = Date.today();
  for (final schedule in schedules) {
    if (schedule.dosingBasis != DosingBasis.mass) continue;
    final blend = _blendFor(schedule, supplies, sorted, blends);
    final isIntravenous =
        isGivenIntravenously(bySchedule[schedule.id] ?? const []);
    final records = DoseHistory(
      regimenOf(schedule),
      bySchedule[schedule.id] ?? const [],
    ).between(today, today.add(const Duration(days: plannedDays)));
    for (final record in records) {
      if (record.isAnswered || record.due.dose <= Decimal.zero) continue;
      for (final (molecule, amount) in _contentsOf(
        schedule.molecule,
        record.due.dose,
        [if (blend != null) (blend, record.due.dose)],
        compoundFor,
      )) {
        planned
            .putIfAbsent(
                _keyOf(molecule, schedule.administrationRoute, isIntravenous),
                () => [])
            .add((time: record.dateTime, amount: amount.toDouble()));
      }
    }
  }

  return [
    for (final MapEntry(:key, value: (molecule, doses)) in taken.entries)
      if (_halfLifeOf(molecule, key, compoundFor, facts)
          case (final halfLife, final source))
        CompoundCurve(
          molecule: molecule,
          route: key.route,
          isIntravenous: key.isIntravenous,
          halfLife: halfLife,
          source: source,
          taken: doses,
          planned: planned[key] ?? const [],
        ),
  ].sortedByCompare((it) => it.taken.last.time, (a, b) => b.compareTo(a));
}

(HalfLife?, Fact?) _halfLifeOf(
  Molecule molecule,
  CurveKey key,
  Compound? Function(Molecule molecule) compoundFor,
  Iterable<Fact> facts,
) {
  if (compoundFor(molecule)?.typedHalfLife case final typed?) {
    return (typed, null);
  }
  final source = sourcedHalfLife(
    molecule,
    key.route,
    facts,
    isIntravenous: key.isIntravenous,
  );
  return (source?.halfLife, source);
}

/// @agent claude-opus-5-6
Fact? sourcedHalfLife(
  Molecule molecule,
  AdministrationRoute route,
  Iterable<Fact> facts, {
  bool isIntravenous = false,
}) =>
    facts.firstWhereOrNull((fact) =>
        fact.halfLife != null &&
        fact.holdsFor(route.nameInFacts(isIntravenous: isIntravenous)) &&
        fact.compounds.contains(molecule.normalizedName));

Map<int, List<(VialHistory, Decimal)>> _blendsOfDoses(
    SupplyItemProvider supplies) {
  final blends = <int, List<(VialHistory, Decimal)>>{};
  for (final item in supplies.medicationItems) {
    final history = supplies.historyOf(item.id);
    if (history?.vial?.parts.isEmpty ?? true) continue;
    for (final step in history!.steps) {
      if (step.dose case final dose?) {
        blends.putIfAbsent(dose.intakeId, () => []).add((history, dose.amount));
      }
    }
  }
  return blends;
}

VialHistory? _blendFor(
  MedicationSchedule schedule,
  SupplyItemProvider supplies,
  List<MedicationIntake> sorted,
  Map<int, List<(VialHistory, Decimal)>> blends,
) {
  final inUse = supplies.getMostUsedItemForMedication(
      schedule.molecule, schedule.administrationRoute, schedule.ester);
  if (inUse != null) {
    final history = supplies.historyOf(inUse.id);
    return history?.vial?.parts.isEmpty ?? true ? null : history;
  }
  final last = sorted.lastWhereOrNull((it) =>
      it.molecule == schedule.molecule &&
      it.administrationRoute == schedule.administrationRoute);
  return blends[last?.id]?.last.$1;
}

List<(Molecule, Rational)> _contentsOf(
  Molecule molecule,
  Decimal dose,
  List<(VialHistory, Decimal)> blends,
  Compound? Function(Molecule molecule) compoundFor,
) {
  Molecule moleculeOf(CompoundPart part) =>
      Molecule(name: part.compound, massUnit: part.rawUnit);
  final rest = dose - blends.fold(Decimal.zero, (sum, it) => sum + it.$2);
  final compound = compoundFor(molecule);
  final total = compound != null && compound.knowsShares
      ? blendTotal(compound.parts).value
      : null;
  final parts = compound != null && (compound.isTablet || total != null)
      ? compound.parts
      : const <CompoundPart>[];
  return [
    for (final (part, amount) in partsOfDose(blends))
      (moleculeOf(part), amount),
    if (rest > Decimal.zero)
      if (parts.isEmpty)
        (molecule, rest.toRational())
      else
        for (final part in parts)
          (
            moleculeOf(part),
            (part.amount * rest).toRational() /
                (total ?? Decimal.one).toRational(),
          ),
  ].where((it) => it.$2 > Rational.zero && !_isEstradiol(it.$1)).toList();
}
