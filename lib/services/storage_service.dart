import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pomodoro_settings.dart';
import '../models/reminder_item.dart';
import '../models/todo_item.dart';

class StorageService {
  static const _remindersKey = 'waqti_reminders_v1';
  static const _todosKey = 'waqti_todos_v1';
  static const _pomodoroSettingsKey = 'waqti_pomodoro_settings_v1';
  static const _pomodoroStatsKey = 'waqti_pomodoro_stats_v1';
  static const _localeKey = 'waqti_locale_v1';
  static const _darkModeKey = 'waqti_dark_mode_v1';

  Future<List<ReminderItem>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remindersKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ReminderItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveReminders(List<ReminderItem> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(reminders.map((e) => e.toJson()).toList());
    await prefs.setString(_remindersKey, encoded);
  }

  Future<List<TodoItem>> loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_todosKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => TodoItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTodos(List<TodoItem> todos) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(todos.map((e) => e.toJson()).toList());
    await prefs.setString(_todosKey, encoded);
  }

  Future<PomodoroSettings> loadPomodoroSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pomodoroSettingsKey);
    if (raw == null) return const PomodoroSettings();
    return PomodoroSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> savePomodoroSettings(PomodoroSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pomodoroSettingsKey, jsonEncode(settings.toJson()));
  }

  Future<PomodoroStats> loadTodayStats(String todayKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pomodoroStatsKey);
    if (raw == null) return PomodoroStats(dateKey: todayKey);
    final stats =
        PomodoroStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (stats.dateKey != todayKey) {
      return PomodoroStats(dateKey: todayKey);
    }
    return stats;
  }

  Future<void> saveTodayStats(PomodoroStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pomodoroStatsKey, jsonEncode(stats.toJson()));
  }

  Future<String> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_localeKey) ?? 'ar';
  }

  Future<void> saveLocale(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, langCode);
  }

  Future<bool> loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, isDark);
  }
}
