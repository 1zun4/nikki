import 'dart:convert';

import 'package:mona/data/model/date.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
class Food {
  final String source;
  final String key;
  final String? name;
  final String? producer;
  final String? unit;
  final Map<String, double> nutrients;

  const Food({
    required this.source,
    required this.key,
    this.name,
    this.producer,
    this.unit,
    this.nutrients = const {},
  });

  factory Food.fromMap(Map<String, Object?> map) => Food(
        source: map['source'] as String,
        key: map['key'] as String,
        name: map['name'] as String?,
        producer: map['producer'] as String?,
        unit: map['unit'] as String?,
        nutrients: Map<String, double>.from(
            jsonDecode(map['nutrients'] as String) as Map),
      );

  Map<String, Object?> toMap() => {
        'id': idFor('$source/nikki_foods', key),
        'source': source,
        'key': key,
        'name': name,
        'producer': producer,
        'unit': unit,
        'nutrients': jsonEncode(nutrients),
      };
}

/// @agent claude-opus-5-6
class Meal {
  final String day;
  final DateTime? time;
  final String daytime;
  final String? food;
  final String? name;
  final String? producer;
  final double? amount;
  final String? unit;
  final String? serving;
  final double? servingQuantity;
  final Map<String, double> nutrients;
  final String source;
  final String key;

  const Meal({
    required this.day,
    this.time,
    required this.daytime,
    this.food,
    this.name,
    this.producer,
    this.amount,
    this.unit,
    this.serving,
    this.servingQuantity,
    this.nutrients = const {},
    required this.source,
    required this.key,
  });

  factory Meal.fromMap(Map<String, Object?> map) => Meal(
        day: map['day'] as String,
        time: DateTime.tryParse(map['time'] as String? ?? ''),
        daytime: map['daytime'] as String,
        food: map['food'] as String?,
        name: map['name'] as String?,
        producer: map['producer'] as String?,
        amount: map['amount'] as double?,
        unit: map['unit'] as String?,
        serving: map['serving'] as String?,
        servingQuantity: map['servingQuantity'] as double?,
        nutrients: Map<String, double>.from(
            jsonDecode(map['nutrients'] as String) as Map),
        source: map['source'] as String,
        key: map['key'] as String,
      );

  Date get date => Date.fromString('${day}T00:00:00Z');

  double? get energyKcal => nutrients['energy_kcal'];

  Map<String, Object?> toMap() => {
        'day': day,
        'time': time?.toIso8601String(),
        'daytime': daytime,
        'food': food,
        'name': name,
        'producer': producer,
        'amount': amount,
        'unit': unit,
        'serving': serving,
        'servingQuantity': servingQuantity,
        'nutrients': jsonEncode(nutrients),
        'source': source,
        'key': key,
      };
}
