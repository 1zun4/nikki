import 'dart:convert';
import 'dart:typed_data';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// @agent claude-opus-5-6
String shownDate(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}, ${date.year}';

/// @agent claude-opus-5-6
String shownTime(int hour, [int minute = 0]) =>
    '${(hour + 11) % 12 + 1}:${'$minute'.padLeft(2, '0')} '
    '${hour < 12 ? 'AM' : 'PM'}';

/// @agent claude-opus-5-6
String shown(DateTime wall, {String zone = 'GMT+1', bool has24Hours = false}) =>
    '${shownDate(wall)} '
    '${has24Hours ? '${'${wall.hour}'.padLeft(2, '0')}:${'${wall.minute}'.padLeft(2, '0')}' : shownTime(wall.hour, wall.minute)}'
    ' $zone';

/// @agent claude-opus-5-6
Uint8List asExport(Map<String, Object?> export) =>
    utf8.encode(const JsonEncoder.withIndent('  ').convert(export));

/// @agent claude-opus-5-6
Map<String, Object?> anExport({
  String? timezone = 'Europe/Berlin',
  Object formatVersion = 9,
  String exportedAt = 'Mar 1, 2026 9:00 AM GMT+1',
  Map<String, Object?> account = const {},
  List<Map<String, Object?>> plans = const [],
  List<Map<String, Object?>> changes = const [],
  List<Map<String, Object?>> planned = const [],
  List<Map<String, Object?>> doses = const [],
  List<Map<String, Object?>> inventory = const [],
  List<Map<String, Object?>> limits = const [],
  List<Map<String, Object?>> liquids = const [],
  List<Map<String, Object?>> batches = const [],
  List<Map<String, Object?>> sites = const [],
  List<Map<String, Object?>> checks = const [],
  Map<String, Object?> more = const {},
}) =>
    {
      'metadata': {
        'app': 'peptidetracker.ai',
        'format_version': formatVersion,
        'exported_at': exportedAt,
      },
      'account': {
        'email': null,
        'first_name': 'Robin',
        'last_name': null,
        'timezone': timezone,
        ...account,
      },
      'treatment_plans': plans,
      'treatment_plan_changes': changes,
      'planned_dose_history': planned,
      'dose_history': doses,
      'inventory': inventory,
      'low_inventory_thresholds': limits,
      'mixing_liquids': liquids,
      'batches': batches,
      'volume_adjustments': const <Object?>[],
      'injection_locations': sites,
      'symptom_checks': checks,
      'symptoms': const <Object?>[],
      'health_connection': null,
      ...more,
    };

const _added = 'Jan 1, 2026 8:00 AM GMT+1';

/// @agent claude-opus-5-6
Map<String, Object?> aDosing({
  String pattern = 'Weekdays',
  List<String> weekdays = const ['Monday', 'Wednesday', 'Friday'],
  Object? every,
  Object? daysOn,
  Object? daysOff,
  List<String> times = const ['9:00 PM'],
  String? countingFrom,
  String starts = 'Jan 5, 2026',
  String? ends,
  String? amount = '0.25',
  String unit = 'mg',
  String? draw = '10',
  List<Object?> steps = const [],
}) =>
    {
      'dosing_pattern': pattern,
      'repeat_every_days': every,
      'weekdays': weekdays,
      'days_on': daysOn,
      'days_off': daysOff,
      'dose_times': times,
      'counting_from': countingFrom,
      'starts': starts,
      'ends': ends,
      'dose': amount == null
          ? null
          : {
              'amount': amount,
              'unit': unit,
              'draw_amount': draw,
              'steps': steps,
            },
    };

/// @agent claude-opus-5-6
Map<String, Object?> aPlan({
  String compound = 'Ipamorelin',
  String? name,
  String person = 'Robin',
  List<Map<String, Object?>>? dosing,
  Map<String, Object?>? whenNeeded,
  String deliveryMethod = 'Injection (Subcutaneous)',
  Object? washouts,
  String status = 'Active',
  String? paused,
  String? notes,
  String? color,
  String added = _added,
  String lastUpdated = _added,
}) =>
    {
      'compound': compound,
      'name': name ?? compound,
      'for': person,
      'color': color,
      'delivery_method': deliveryMethod,
      'draw_unit': 'units',
      'rotation_group': null,
      'dose_when_needed': whenNeeded,
      'dosing_schedules': dosing ?? [aDosing()],
      'washouts': washouts,
      'status': status,
      'paused': paused,
      'notes': notes,
      'added': added,
      'last_updated': lastUpdated,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aChange({
  String compound = 'Ipamorelin',
  String? plan,
  String person = 'Robin',
  String from = 'Active',
  required String to,
  String? reason,
  String? reasonText,
  List<String> symptoms = const [],
  required String changed,
}) =>
    {
      'treatment_plan': plan ?? compound,
      'for': person,
      'compound': compound,
      'from': from,
      'to': to,
      'by': null,
      'reason': reason,
      'reason_text': reasonText,
      'symptoms_named': symptoms,
      'changed': changed,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aPlannedDose(
  String scheduledFor, {
  String compound = 'Ipamorelin',
  String? plan,
  String person = 'Robin',
  String amount = '0.25',
  String unit = 'mg',
  String status = 'Taken',
  String? reason,
  String? reasonText,
}) =>
    {
      'treatment_plan': plan ?? compound,
      'for': person,
      'compound': compound,
      'scheduled_for': scheduledFor,
      'dose': {'amount': amount, 'unit': unit},
      'status': status,
      'skip_reason': reason,
      'skip_reason_text': reasonText,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aLoggedDose(
  String taken, {
  String compound = 'Ipamorelin',
  String? plan,
  String person = 'Robin',
  String? kind = 'Vial',
  String? label,
  String? site = 'Left Thigh',
  String amount = '0.25',
  String unit = 'mg',
  String deliveryMethod = 'Injection (Subcutaneous)',
  String? drawn = '0.1',
  String? secondLabel,
  String? secondDrawn,
  String? syringe,
  String? device,
  String? notes,
  String? added,
}) =>
    {
      'treatment_plan': plan ?? compound,
      'for': person,
      'compound': compound,
      'inventory_kind': kind,
      'inventory_label': label,
      'injection_location': site,
      'dose': {
        'amount': amount,
        'unit': unit,
        'delivery_method': deliveryMethod,
        'draw_volume_ml': drawn,
        'second_vial_label': secondLabel,
        'second_vial_draw_volume_ml': secondDrawn,
        'quantity_used': null,
        'syringe_size_ml': syringe,
        'device': device,
      },
      'taken': taken,
      'notes': notes,
      'added': added ?? taken,
      'last_updated': added ?? taken,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aStoredVial({
  String kind = 'Vial',
  String compound = 'Ipamorelin',
  String? label,
  String person = 'Robin',
  String status = 'Mixed',
  String amount = '5',
  String unit = 'mg',
  List<Map<String, Object?>> components = const [],
  String? brand,
  String? pharmacy,
  String? lot,
  String? liquid = '2',
  String? left = '1.5',
  String? syringe,
  String? liquidLabel,
  String? mixed = 'Jan 4, 2026',
  String? opened = 'Jan 4, 2026',
  String? expires,
  String? notes,
  String? batchAdded,
  String added = _added,
}) =>
    {
      'kind': kind,
      'compound': compound,
      'label': label,
      'used_for': person,
      'status': status,
      'powder': {'amount': amount, 'unit': unit},
      'components': components,
      'brand': brand,
      'pharmacy': pharmacy,
      'lot': lot,
      'mixing_liquid_volume_ml': liquid,
      'remaining_volume_ml': left,
      'syringe_size_ml': syringe,
      'device': null,
      'mixing_liquid_label': liquidLabel,
      'mixing_liquid_contributions': const <Object?>[],
      'mixed': mixed,
      'opened': opened,
      'expires': expires,
      'notes': notes,
      'batch_added': batchAdded,
      'added': added,
      'last_updated': added,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aPowder({
  String compound = 'Ipamorelin',
  String? label,
  String person = 'Robin',
  String amount = '5',
  String unit = 'mg',
  String? brand,
  String? notes,
  String added = _added,
}) =>
    aStoredVial(
      compound: compound,
      label: label,
      person: person,
      status: 'Powder only',
      amount: amount,
      unit: unit,
      brand: brand,
      notes: notes,
      liquid: null,
      left: null,
      mixed: null,
      opened: null,
      added: added,
    );

/// @agent claude-opus-5-6
Map<String, Object?> aLiquid({
  String status = 'Active',
  String? label,
  String person = 'Robin',
  String? brand = 'Clearwell',
  String? lot,
  String volume = '30',
  String? opened,
  String? expires,
  String? discardAfter,
  String? notes,
  String? batchAdded,
  String added = _added,
}) =>
    {
      'kind': 'BAC water',
      'status': status,
      'label': label,
      'used_for': person,
      'brand': brand,
      'lot': lot,
      'volume_ml': volume,
      'opened': opened,
      'printed_expiration': expires,
      'discard_after': discardAfter,
      'flagged': null,
      'warnings': const <Object?>[],
      'notes': notes,
      'batch_added': batchAdded,
      'added': added,
      'last_updated': added,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aStoredBatch({
  String kind = 'BAC water',
  String? compound,
  String? brand = 'Clearwell',
  String? lot = 'CW-7',
  String? country,
  String? notes,
  int? containers = 2,
  String added = _added,
}) =>
    {
      'kind': kind,
      'compound': compound,
      'brand': brand,
      'product_name': null,
      'pharmacy': null,
      'batch': null,
      'lot': lot,
      'country_of_origin': country,
      'printed_expiration': null,
      'notes': notes,
      'containers': containers,
      'added': added,
      'last_updated': added,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aSite(String name,
        {String person = 'Robin', String? lastUsed}) =>
    {
      'name': name,
      'for': person,
      'last_used': lastUsed,
      'added': _added,
      'last_updated': _added,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aLimit(String container, String amount, String unit,
        {bool customized = false}) =>
    {
      'container': container,
      'amount': amount,
      'unit': unit,
      'customized': customized,
    };

/// @agent claude-opus-5-6
Map<String, Object?> aCheck({
  String from = 'Jan 5, 2026',
  String to = 'Jan 11, 2026',
  String? answered,
  String? answer,
}) =>
    {
      'kind': 'Baseline',
      'asked': 'Jan 12, 2026 8:00 AM GMT+1',
      'week_from': from,
      'week_to': to,
      'answered': answered,
      'answer': answer,
      'options_offered': const ['Felt fine', 'Something to note'],
    };
