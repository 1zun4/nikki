import 'package:collection/collection.dart';
import 'package:mona/data/model/fact.dart';

/// @agent claude-opus-5-6
enum FactScope { itself, withOthers, several, others, part }

/// @agent claude-opus-5-6
class ScopedFacts {
  final FactScope scope;
  final Set<String> compounds;
  final Set<String> alongside;
  final Set<String> parts;
  final List<Fact> facts;

  const ScopedFacts({
    required this.scope,
    required this.compounds,
    required this.alongside,
    required this.parts,
    required this.facts,
  });
}

/// @agent claude-opus-5-6
class CompoundFacts {
  static const order = [
    FactAspect.status,
    FactAspect.mechanism,
    FactAspect.studied,
    FactAspect.dose,
    FactAspect.taking,
    FactAspect.halfLife,
    FactAspect.sideEffects,
    FactAspect.warnings,
    FactAspect.storage,
    FactAspect.units,
    FactAspect.labs,
  ];

  final Map<FactAspect, List<ScopedFacts>> byAspect;

  CompoundFacts(
    Iterable<Fact> facts, {
    required String compound,
    Set<String> parts = const {},
  }) : byAspect = _sorted(facts, compound, parts);

  bool get isEmpty => byAspect.isEmpty;

  int countOf(FactAspect aspect) =>
      byAspect[aspect]?.map((it) => it.facts.length).sum ?? 0;

  static Map<FactAspect, List<ScopedFacts>> _sorted(
    Iterable<Fact> facts,
    String compound,
    Set<String> parts,
  ) {
    FactScope? scopeOf(Fact fact) {
      final names = {...fact.compounds, ...fact.alongside};
      if (fact.compounds.contains(compound)) {
        if (fact.compounds.length > 1) return FactScope.several;
        return fact.alongside.isEmpty ? FactScope.itself : FactScope.withOthers;
      }
      if (names.contains(compound)) return FactScope.others;
      return names.any(parts.contains) ? FactScope.part : null;
    }

    const sameNames = SetEquality<String>();
    final sorted = <FactAspect, List<ScopedFacts>>{};
    final byAspect = facts.toSet().groupListsBy(
          (fact) => fact.aspect ?? FactAspect.taking,
        );
    for (final aspect in order) {
      final groups = <ScopedFacts>[];
      for (final fact in byAspect[aspect] ?? const <Fact>[]) {
        final scope = scopeOf(fact);
        if (scope == null) continue;
        final compounds = fact.compounds.toSet();
        final alongside = fact.alongside.toSet();
        final group = groups.firstWhereOrNull((it) =>
            it.scope == scope &&
            sameNames.equals(it.compounds, compounds) &&
            sameNames.equals(it.alongside, alongside));
        if (group != null) {
          group.facts.add(fact);
        } else {
          groups.add(ScopedFacts(
            scope: scope,
            compounds: compounds,
            alongside: alongside,
            parts: {
              if (scope == FactScope.part)
                ...compounds.union(alongside).intersection(parts),
            },
            facts: [fact],
          ));
        }
      }
      if (groups.isEmpty) continue;
      sorted[aspect] = groups.sorted((a, b) => a.scope == b.scope
          ? groups.indexOf(a).compareTo(groups.indexOf(b))
          : a.scope.index.compareTo(b.scope.index));
    }
    return sorted;
  }
}
