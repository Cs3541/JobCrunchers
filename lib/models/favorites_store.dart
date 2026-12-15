import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesStore extends ChangeNotifier {
  static const _salaryJobsKey = 'favorite_salary_jobs';
  static const _aiJobsKey = 'favorite_ai_jobs';
  static const _citiesKey = 'favorite_cities';
  static const _skillsKey = 'favorite_skills';
  static const _resourcesKey = 'favorite_resources';

  SharedPreferences? _prefs;
  bool _initialized = false;

  final Set<int> salaryJobIds = {};
  final Set<int> aiJobIds = {};
  final Set<String> cities = {};
  final Set<String> skills = {};
  final Set<String> resources = {};

  Future<void> initialize() async {
    if (_initialized) return;

    _prefs = await SharedPreferences.getInstance();

    salaryJobIds.addAll(
      (_prefs!.getStringList(_salaryJobsKey) ?? [])
          .map(int.tryParse)
          .whereType<int>(),
    );

    aiJobIds.addAll(
      (_prefs!.getStringList(_aiJobsKey) ?? [])
          .map(int.tryParse)
          .whereType<int>(),
    );

    cities.addAll(_prefs!.getStringList(_citiesKey) ?? []);
    skills.addAll(_prefs!.getStringList(_skillsKey) ?? []);
    resources.addAll(_prefs!.getStringList(_resourcesKey) ?? []);

    _initialized = true;
    notifyListeners();
  }

  Future<void> _save() async {
    if (_prefs == null) return;

    await _prefs!.setStringList(
      _salaryJobsKey,
      salaryJobIds.map((id) => id.toString()).toList(),
    );

    await _prefs!.setStringList(
      _aiJobsKey,
      aiJobIds.map((id) => id.toString()).toList(),
    );

    await _prefs!.setStringList(_citiesKey, cities.toList());
    await _prefs!.setStringList(_skillsKey, skills.toList());
    await _prefs!.setStringList(_resourcesKey, resources.toList());
  }

  Future<void> toggleSalaryJob(int id) async {
    if (!salaryJobIds.add(id)) salaryJobIds.remove(id);
    notifyListeners();
    await _save();
  }

  Future<void> toggleAiJob(int id) async {
    if (!aiJobIds.add(id)) aiJobIds.remove(id);
    notifyListeners();
    await _save();
  }

  Future<void> toggleCity(String city) async {
    if (!cities.add(city)) cities.remove(city);
    notifyListeners();
    await _save();
  }

  Future<void> toggleSkill(String skill) async {
    if (!skills.add(skill)) skills.remove(skill);
    notifyListeners();
    await _save();
  }

  Future<void> toggleResource(String id) async {
    if (!resources.add(id)) resources.remove(id);
    notifyListeners();
    await _save();
  }

  bool isSalaryJobFavorite(int id) => salaryJobIds.contains(id);
  bool isAiJobFavorite(int id) => aiJobIds.contains(id);
  bool isCityFavorite(String city) => cities.contains(city);
  bool isSkillFavorite(String skill) => skills.contains(skill);
  bool isResourceFavorite(String id) => resources.contains(id);

  bool get isInitialized => _initialized;
}
