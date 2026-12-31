import 'package:mona/data/model/date.dart';

/// @agent claude-opus-5-6
class SupplyBatch {
  final int id;
  final String name;
  final Date? boughtOn;
  final String? note;

  const SupplyBatch({
    required this.id,
    required this.name,
    this.boughtOn,
    this.note,
  });

  factory SupplyBatch.fromMap(Map<String, Object?> map) => SupplyBatch(
        id: map['id'] as int,
        name: map['name'] as String,
        boughtOn: (map['boughtOn'] as String?)?.toDate,
        note: map['note'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'boughtOn': boughtOn?.toString(),
        'note': note,
      };
}
