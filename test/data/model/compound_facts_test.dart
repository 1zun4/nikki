import 'package:flutter_test/flutter_test.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/compound_facts.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/fact_provider.dart';

import '../../library.dart';

Fact _fact(
  String id,
  List<String> compounds, {
  List<String> alongside = const [],
  FactAspect? aspect = FactAspect.warnings,
}) =>
    Fact(
      id: id,
      compounds: compounds,
      alongside: alongside,
      aspect: aspect,
      text: LocalizedText(en: id, de: id),
      sources: [
        FactSource(
          kind: SourceKind.report,
          name: 'Source',
          url: 'https://example.org',
          quote: 'Quote',
          checkedBy: QuoteCheck.hand,
          checkedOn: DateTime.utc(2026, 12, 31),
        ),
      ],
    );

/// @agent claude-opus-5-6
void main() {
  final facts = FactProvider(topics: factTopics());

  CompoundFacts on(String key) {
    final compound = CompoundCatalogue.byName(key)!;
    return CompoundFacts(
      facts.factsOn(compound),
      compound: key,
      parts: CompoundCatalogue.partsOf(compound),
    );
  }

  List<String> idsOf(CompoundFacts facts) => [
        for (final groups in facts.byAspect.values)
          for (final group in groups)
            for (final fact in group.facts) fact.id,
      ];

  test('shows a fact once that is given twice', () {
    final fact = _fact('itself', ['a']);
    expect(idsOf(CompoundFacts([fact, fact], compound: 'a')), ['itself']);
  });

  test('sorts the own facts before those of a group, of others and of parts',
      () {
    final sorted = CompoundFacts(
      [
        _fact('part', ['b']),
        _fact('others', ['x'], alongside: ['a']),
        _fact('several', ['a', 'y']),
        _fact('with others', ['a'], alongside: ['x']),
        _fact('itself', ['a']),
        _fact('unrelated', ['z']),
      ],
      compound: 'a',
      parts: {'b'},
    );

    expect(
        idsOf(sorted), ['itself', 'with others', 'several', 'others', 'part']);
    expect(
      [for (final it in sorted.byAspect[FactAspect.warnings]!) it.scope],
      FactScope.values,
    );
    expect(sorted.byAspect[FactAspect.warnings]!.last.parts, {'b'});
    expect(sorted.countOf(FactAspect.warnings), 5);
    expect(sorted.countOf(FactAspect.storage), 0);
  });

  test('keeps facts about the same compounds together, in their order', () {
    final sorted = CompoundFacts(
      [
        _fact('1', ['a', 'b']),
        _fact('2', ['a', 'c']),
        _fact('3', ['b', 'a']),
        _fact('3b', ['a', 'b'], alongside: ['c']),
      ],
      compound: 'a',
    );
    expect(idsOf(sorted), ['1', '3', '2', '3b']);
    expect(sorted.byAspect[FactAspect.warnings], hasLength(3));
  });

  test('has an aspect only when there is a fact for it, in reading order', () {
    expect(CompoundFacts.order, unorderedEquals(FactAspect.values));
    final keys = on('semaglutide').byAspect.keys.toList();
    expect(keys, [
      FactAspect.status,
      FactAspect.mechanism,
      FactAspect.studied,
      FactAspect.dose,
      FactAspect.taking,
      FactAspect.halfLife,
      FactAspect.sideEffects,
      FactAspect.warnings,
      FactAspect.storage,
    ]);
    expect(on('snap-8').byAspect.keys, [FactAspect.studied]);
    expect(on('adipotide').isEmpty, isTrue);
  });

  test('puts a fact without an aspect under how to take it', () {
    final sorted = CompoundFacts([
      _fact('1', ['a'], aspect: null)
    ], compound: 'a');
    expect(sorted.byAspect.keys, [FactAspect.taking]);
  });

  test('shows every fact that names a compound, and each once', () {
    for (final compound in CompoundCatalogue.all) {
      final names = {compound.key, ...CompoundCatalogue.partsOf(compound)};
      final shown = idsOf(on(compound.key));
      expect(shown.toSet(), hasLength(shown.length), reason: compound.key);
      expect(
        shown.toSet(),
        {
          for (final fact in facts.allFacts)
            if (fact.compounds.any(names.contains) ||
                fact.alongside.any(names.contains))
              fact.id,
        },
        reason: compound.key,
      );
    }
  });

  test('says which facts of a combination are about its parts', () {
    final klow = on('klow');
    final parts = {
      for (final groups in klow.byAspect.values)
        for (final group in groups) ...group.parts,
    };
    expect(parts, {'bpc-157', 'tb-500', 'ghk-cu', 'kpv'});
    for (final groups in klow.byAspect.values) {
      expect(groups.every((it) => it.scope == FactScope.part), isTrue);
    }
    final cagriSema = on('cagrisema').byAspect[FactAspect.studied]!;
    expect(cagriSema.first.scope, FactScope.itself);
    expect(cagriSema.last.scope, FactScope.part);
  });

  test('every compound that facts are about has a page', () {
    final names = {for (final fact in facts.allFacts) ...fact.compounds};
    expect(names.where((it) => !CompoundCatalogue.contains(it)), isEmpty);
  });

  test('every known compound is in exactly one group', () {
    final grouped = [
      for (final keys in CompoundCatalogue.groups.values) ...keys,
    ];
    expect(grouped,
        unorderedEquals([for (final it in CompoundCatalogue.all) it.key]));
    expect(CompoundCatalogue.groups.keys, CompoundGroup.values);
  });

  test('every part of a combination is a known compound', () {
    for (final compound in CompoundCatalogue.all) {
      final parts = CompoundCatalogue.partsOf(compound);
      expect(parts.every(CompoundCatalogue.contains), isTrue);
      expect(parts, isNot(contains(compound.key)));
      expect(parts.isNotEmpty,
          {'klow', 'cagrisema', 'wolverine blend'}.contains(compound.key));
    }
  });
}
