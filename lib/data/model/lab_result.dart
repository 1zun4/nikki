import 'package:flutter/foundation.dart';
import 'package:mona/data/model/blood_test.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/util/ids.dart';

final _number = RegExp(r'^(?=(\.?\d){1,15}$)\d+(\.\d+)?$');
final _arabicDigit = RegExp('[٠-٩۰-۹]');
final _decimalSeparator = RegExp('[,٫]');
final _spaces = RegExp(r'\s+');
final _slash = RegExp(r'\s*/\s*');
final _litre = RegExp(r'(^|/|\s)([dcmµnpf]?)l(?![a-zA-Zµ])');

/// @agent claude-opus-5-6
enum LabBound {
  exact('='),
  below('<'),
  above('>');

  const LabBound(this.symbol);

  final String symbol;

  LabBound get next => values[(index + 1) % values.length];
}

/// @agent claude-opus-5-6
@immutable
class LabResult {
  final int id;
  final String marker;
  final LabBound bound;
  final String value;
  final String unit;
  final String? referenceRange;

  LabResult({
    int? id,
    required this.marker,
    this.bound = LabBound.exact,
    required this.value,
    required this.unit,
    this.referenceRange,
  }) : id = id ?? randomId() {
    if (marker.trim().isEmpty) throw ArgumentError('marker is blank');
    if (!_number.hasMatch(value)) throw ArgumentError('no number: $value');
  }

  LabResult.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int,
          marker: map['marker'] as String,
          bound: LabBound.values.byName(map['bound'] as String),
          value: map['value'] as String,
          unit: map['unit'] as String,
          referenceRange: map['referenceRange'] as String?,
        );

  static Map<String, Object?> checked(Map<String, Object?> map) {
    LabResult.fromMap(map);
    return map;
  }

  static String? valueFrom(String typed) {
    final number = typed
        .trim()
        .replaceAllMapped(_arabicDigit, (it) => '${it[0]!.codeUnitAt(0) & 0xF}')
        .replaceAll(_decimalSeparator, '.');
    return _number.hasMatch(number) ? number : null;
  }

  LabMarker? get knownMarker => LabMarker.named(marker);

  String get markerKey => knownMarker?.name ?? markerKeyOf(marker);

  static String markerKeyOf(String marker) =>
      marker.trim().toLowerCase().replaceAll(_spaces, ' ');

  String get unitKey => unit
      .trim()
      .replaceAll('μ', 'µ')
      .replaceAll(_spaces, ' ')
      .replaceAll(_slash, '/')
      .replaceAllMapped(_litre, (it) => '${it[1]}${it[2]}L');

  double get number => double.parse(value);

  Map<String, Object?> toMap() => {
        'id': id,
        'marker': marker,
        'bound': bound.name,
        'value': value,
        'unit': unit,
        'referenceRange': referenceRange,
      };

  @override
  bool operator ==(Object other) =>
      other is LabResult && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => id.hashCode;
}

/// @agent claude-opus-5-6
typedef LabEntry = ({BloodTest test, LabResult result});
