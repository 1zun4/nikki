import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/ui/views/household/person_bar.dart';
import 'package:patrol/patrol.dart';

import '../test/services/import/peptide_tracker_exports.dart';
import 'support/helpers.dart';

const _nothingNew = 'Everything in this file is already in Nikki.';

/// @agent claude-opus-5-6
Map<String, Object?> _export({
  String notes = 'a bit sore',
  List<Map<String, Object?>> moreDoses = const [],
}) =>
    anExport(
      plans: [
        aPlan(
          status: 'Ended',
          dosing: [aDosing(ends: 'Jan 9, 2026')],
          lastUpdated: 'Jan 10, 2026 9:00 AM GMT+1',
        ),
      ],
      changes: [
        aChange(to: 'Ended', changed: 'Jan 10, 2026 9:00 AM GMT+1'),
      ],
      planned: [
        aPlannedDose('Jan 5, 2026 9:00 PM GMT+1'),
        aPlannedDose('Jan 7, 2026 9:00 PM GMT+1', status: 'Skipped'),
        aPlannedDose('Jan 9, 2026 9:00 PM GMT+1'),
      ],
      doses: [
        aLoggedDose('Jan 5, 2026 9:10 PM GMT+1', notes: notes),
        aLoggedDose('Jan 9, 2026 9:05 PM GMT+1', person: 'Robin'),
        aLoggedDose('Jan 11, 2026 10:00 AM GMT+1',
            compound: 'Semaglutide', person: 'Kim', amount: '0.5', kind: null),
        ...moreDoses,
      ],
      inventory: [aStoredVial(label: 'Blue cap', left: '1.5')],
      sites: [aSite('Left Thigh')],
    );

/// @agent claude-opus-5-6
void main() {
  patrolTest('moves a diary from Peptide Tracker, and the second time nothing',
      ($) async {
    final file = download(asExport(_export()));
    await $.launchApp();

    await $.openImport(file);
    await $('Peptide Tracker').waitUntilVisible();
    await $('Who is Kim?').scrollTo().tap();
    await $('Leave out').tap();
    await $.waitUntilGone($("That's me"));
    await $('2 of 3 can be imported').scrollTo(maxScrolls: 40);
    await $(importConfirm).tap();
    await $.waitUntilGone($(importConfirm));

    await $.goBack();
    await $.openIntakes();
    await $('Jan 5, 2026').waitUntilVisible();
    expect($('Jan 9, 2026'), findsOneWidget);
    expect($('Jan 11, 2026'), findsNothing);
    await $.openSupplies();
    await $('Blue cap').tap();
    await $('1.5\u00A0mL').waitUntilVisible();
    await $(find.textContaining('3.75\u00A0mg')).waitUntilVisible();
    await $(find.byTooltip('Close')).tap();

    await $(Symbols.home_rounded).tap();
    await $.openImport(file);
    await $(_nothingNew).waitUntilVisible();
  });

  patrolTest('brings new doses and replaces a changed one when ticked',
      ($) async {
    await $.launchApp();
    await $.openImport(download(asExport(_export())));
    await $(importConfirm).tap();
    await $.waitUntilGone($(importConfirm));

    final newer = _export(
      notes: 'fine',
      moreDoses: [aLoggedDose('Jan 12, 2026 9:00 PM GMT+1')],
    );
    await $.openImport(download(asExport(newer)));
    await $('Notes: a bit sore → fine').scrollTo(maxScrolls: 60).tap();
    await $(importConfirm).tap();
    await $('2 entries imported').waitUntilVisible();

    await $.goBack();
    await $.openIntakes();
    await $('Jan 12, 2026').waitUntilVisible();
  });

  patrolTest('a file brings a second person with a diary of their own',
      ($) async {
    await $.launchApp();
    await $.openImport(download(asExport(anExport(
      plans: [
        aPlan(
          compound: 'Semaglutide',
          person: 'Kim',
          notes: 'Only after dinner',
          status: 'Ended',
          dosing: [aDosing(ends: 'Jan 11, 2026')],
          lastUpdated: 'Jan 12, 2026 9:00 AM GMT+1',
        ),
      ],
      changes: [
        aChange(
          compound: 'Semaglutide',
          person: 'Kim',
          to: 'Ended',
          changed: 'Jan 12, 2026 9:00 AM GMT+1',
        ),
      ],
      doses: [
        aLoggedDose('Jan 5, 2026 9:10 PM GMT+1'),
        aLoggedDose('Jan 11, 2026 9:10 PM GMT+1',
            compound: 'Semaglutide', person: 'Kim'),
      ],
      inventory: [
        aStoredVial(label: 'Blue cap'),
        aStoredVial(
            compound: 'Semaglutide',
            person: 'Kim',
            label: 'Green cap',
            notes: 'Keep upright'),
      ],
    ))));
    await $(importConfirm).tap();
    await $.waitUntilGone($(importConfirm));
    await $.goBack();

    await $(PersonBar).$('You').waitUntilVisible();
    await $.openIntakes();
    await $('Jan 5, 2026').waitUntilVisible();
    expect($('Jan 11, 2026'), findsNothing);

    await $.showDiaryOf('Kim');
    await $.openIntakes();
    await $('Jan 11, 2026').waitUntilVisible();
    expect($('Jan 5, 2026'), findsNothing);

    await $.showDiaryOf('You');
    await $.openSupplies();
    await $('Blue cap').waitUntilVisible();
    expect($('Green cap'), findsNothing);

    await $.showDiaryOf('Kim');
    await $.openSupplies();
    await $('Green cap').tap();
    await $('Keep upright').scrollTo();
    await $(find.byTooltip('Close')).tap();
    await $(Symbols.home_rounded).tap();
    await $.openSchedules();
    await $('Semaglutide').tap();
    await $('Only after dinner').waitUntilVisible();
  });

  patrolTest('a file with an unknown time zone changes nothing', ($) async {
    await $.launchApp();
    await $(Symbols.settings_rounded).tap();
    final file = download(asExport(anExport(
      timezone: 'Nowhere',
      doses: [aLoggedDose('Jan 5, 2026 9:10 PM GMT+1')],
    )));
    await $(const ValueKey('importFromAppTile'))
        .scrollTo()
        .tap(settlePolicy: SettlePolicy.noSettle);
    await $.pick(file, way: [
      AndroidSelector(contentDescription: 'Show roots'),
      AndroidSelector(text: 'Downloads'),
    ]);
    await $(find.textContaining('Set your time zone')).waitUntilVisible();
    await $.goBack();
    await $.goBack();
    await $.openIntakes();
    expect($('Jan 5, 2026'), findsNothing);
  });
}
