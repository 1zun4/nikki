import 'package:flutter/material.dart';
import 'package:mona/data/model/meal.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/services/repository.dart';

/// @agent claude-opus-5-6
class MealProvider extends ChangeNotifier {
  List<Meal> _meals = [];
  bool _isLoading = true;

  final Repository<Meal> repository;

  MealProvider({Repository<Meal>? repository, int person = yourself})
      : repository = repository ?? _repositoryOf(person) {
    fetchMeals();
  }

  bool get isLoading => _isLoading;

  List<Meal> get meals => _meals;

  Future<void> fetchMeals() async {
    _meals = await repository.getAll();
    _isLoading = false;
    notifyListeners();
  }

  static Repository<Meal> _repositoryOf(int person) => Repository(
        tableName: 'nikki_meals',
        toMap: (it) => it.toMap(),
        fromMap: Meal.fromMap,
        person: person,
      );
}
