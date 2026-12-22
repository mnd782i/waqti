import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../l10n/app_strings.dart';
import '../models/pomodoro_settings.dart';
import '../models/reminder_item.dart';
import '../models/todo_item.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

enum PomodoroPhase { focus, shortBreak, longBreak }

enum TodoFilter { all, pending, completed }

class AppProvider extends ChangeNotifier {
  final StorageService _storage;
  final NotificationService _notifications;
  final Uuid _uuid = const Uuid();
  final Random _random = Random();

  AppProvider({
    StorageService? storage,
    NotificationService? notifications,
  })  : _storage = storage ?? StorageService(),
        _notifications = notifications ?? NotificationService.instance;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String _langCode = 'ar';
  String get langCode => _langCode;
  AppStrings get strings => AppStrings(_langCode);

  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  bool _hasNotificationPermission = true;
  bool get hasNotificationPermission => _hasNotificationPermission;

  // Reminders
  List<ReminderItem> _reminders = [];
  List<ReminderItem> get reminders {
    final sorted = [..._reminders];
    sorted.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return sorted;
  }

  // To-Do List
  List<TodoItem> _todos = [];
  TodoFilter _todoFilter = TodoFilter.all;
  TodoFilter get todoFilter => _todoFilter;

  List<TodoItem> get filteredTodos {
    final list = switch (_todoFilter) {
      TodoFilter.all => [..._todos],
      TodoFilter.pending => _todos.where((t) => !t.isCompleted).toList(),
      TodoFilter.completed => _todos.where((t) => t.isCompleted).toList(),
    };
    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final priorityDiff = b.priority.index.compareTo(a.priority.index);
      if (priorityDiff != 0) return priorityDiff;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  int get totalTodosCount => _todos.length;
  int get completedTodosCount => _todos.where((t) => t.isCompleted).length;

  // Pomodoro
  PomodoroSettings _pomodoroSettings = const PomodoroSettings();
  PomodoroSettings get pomodoroSettings => _pomodoroSettings;

  PomodoroStats _todayStats = PomodoroStats(dateKey: _todayKey());
  PomodoroStats get todayStats => _todayStats;

  PomodoroPhase _currentPhase = PomodoroPhase.focus;
  PomodoroPhase get currentPhase => _currentPhase;

  int _remainingSeconds = 25 * 60;
  int get remainingSeconds => _remainingSeconds;

  int _currentSessionIndex = 1;
  int get currentSessionIndex => _currentSessionIndex;

  bool _isTimerRunning = false;
  bool get isTimerRunning => _isTimerRunning;

  Timer? _timer;

  int get totalPhaseSeconds => switch (_currentPhase) {
        PomodoroPhase.focus => _pomodoroSettings.focusMinutes * 60,
        PomodoroPhase.shortBreak => _pomodoroSettings.shortBreakMinutes * 60,
        PomodoroPhase.longBreak => _pomodoroSettings.longBreakMinutes * 60,
      };

  double get phaseProgress {
    final total = totalPhaseSeconds;
    if (total <= 0) return 0;
    return 1.0 - (_remainingSeconds / total);
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> init({bool initNotifications = true}) async {
    _langCode = await _storage.loadLocale();
    _isDarkMode = await _storage.loadDarkMode();
    _reminders = await _storage.loadReminders();
    _todos = await _storage.loadTodos();
    _pomodoroSettings = await _storage.loadPomodoroSettings();
    _todayStats = await _storage.loadTodayStats(_todayKey());
    _remainingSeconds = _pomodoroSettings.focusMinutes * 60;

    if (initNotifications) {
      await _notifications.init();
      _hasNotificationPermission = await _notifications.hasPermissions();
      for (final r in _reminders.where((r) => r.isEnabled)) {
        await _notifications.scheduleReminder(
          r,
          headerLabel: strings.get('appName'),
        );
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _langCode = _langCode == 'ar' ? 'en' : 'ar';
    await _storage.saveLocale(_langCode);
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    await _storage.saveDarkMode(_isDarkMode);
    notifyListeners();
  }

  Future<void> requestPermissions() async {
    _hasNotificationPermission = await _notifications.requestPermissions();
    notifyListeners();
  }

  Future<void> sendTestAlarm() async {
    await _notifications.showTestAlarm(
      title: '⏰ ${strings.get('appName')}',
      body: strings.isArabic
          ? 'هذا مثال لرسالة التذكير التي ستصلك عند حلول الموعد!'
          : 'This is how your reminder alarm notification will appear!',
    );
  }

  // --- Reminders CRUD ---

  Future<void> addReminder({
    required String title,
    String note = '',
    required DateTime scheduledAt,
    ReminderRepeat repeatMode = ReminderRepeat.none,
    bool soundAsAlarm = true,
  }) async {
    final item = ReminderItem(
      id: _uuid.v4(),
      notificationId: 1000 + _random.nextInt(800000),
      title: title.trim(),
      note: note.trim(),
      scheduledAt: scheduledAt,
      repeatMode: repeatMode,
      isEnabled: true,
      soundAsAlarm: soundAsAlarm,
    );
    _reminders.add(item);
    await _storage.saveReminders(_reminders);
    await _notifications.scheduleReminder(
      item,
      headerLabel: strings.get('appName'),
    );
    notifyListeners();
  }

  Future<void> updateReminder(ReminderItem updated) async {
    final index = _reminders.indexWhere((r) => r.id == updated.id);
    if (index == -1) return;
    _reminders[index] = updated;
    await _storage.saveReminders(_reminders);
    await _notifications.scheduleReminder(
      updated,
      headerLabel: strings.get('appName'),
    );
    notifyListeners();
  }

  Future<void> toggleReminder(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final current = _reminders[index];
    final updated = current.copyWith(isEnabled: !current.isEnabled);
    _reminders[index] = updated;
    await _storage.saveReminders(_reminders);
    await _notifications.scheduleReminder(
      updated,
      headerLabel: strings.get('appName'),
    );
    notifyListeners();
  }

  Future<void> deleteReminder(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final removed = _reminders.removeAt(index);
    await _storage.saveReminders(_reminders);
    await _notifications.cancelReminder(removed.notificationId);
    notifyListeners();
  }

  // --- To-Do CRUD ---

  void setTodoFilter(TodoFilter filter) {
    _todoFilter = filter;
    notifyListeners();
  }

  Future<void> addTodo({
    required String title,
    String description = '',
    TodoPriority priority = TodoPriority.medium,
    TodoCategory category = TodoCategory.personal,
  }) async {
    final item = TodoItem(
      id: _uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      priority: priority,
      category: category,
      createdAt: DateTime.now(),
    );
    _todos.add(item);
    await _storage.saveTodos(_todos);
    notifyListeners();
  }

  Future<void> updateTodo(TodoItem updated) async {
    final index = _todos.indexWhere((t) => t.id == updated.id);
    if (index == -1) return;
    _todos[index] = updated;
    await _storage.saveTodos(_todos);
    notifyListeners();
  }

  Future<void> toggleTodo(String id) async {
    final index = _todos.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final current = _todos[index];
    _todos[index] = current.copyWith(isCompleted: !current.isCompleted);
    await _storage.saveTodos(_todos);
    notifyListeners();
  }

  Future<void> deleteTodo(String id) async {
    _todos.removeWhere((t) => t.id == id);
    await _storage.saveTodos(_todos);
    notifyListeners();
  }

  Future<void> clearCompletedTodos() async {
    _todos.removeWhere((t) => t.isCompleted);
    await _storage.saveTodos(_todos);
    notifyListeners();
  }

  // --- Pomodoro Controls ---

  void startOrPauseTimer() {
    if (_isTimerRunning) {
      _timer?.cancel();
      _isTimerRunning = false;
      notifyListeners();
    } else {
      _isTimerRunning = true;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
          notifyListeners();
        } else {
          _onPhaseCompleted();
        }
      });
      notifyListeners();
    }
  }

  void resetTimer() {
    _timer?.cancel();
    _isTimerRunning = false;
    _remainingSeconds = totalPhaseSeconds;
    notifyListeners();
  }

  void skipPhase() {
    _timer?.cancel();
    _isTimerRunning = false;
    _advancePhase(recordStats: false);
    notifyListeners();
  }

  Future<void> _onPhaseCompleted() async {
    _timer?.cancel();
    _isTimerRunning = false;

    final wasFocus = _currentPhase == PomodoroPhase.focus;
    await _advancePhase(recordStats: true);

    await _notifications.showPomodoroNotification(
      title: wasFocus
          ? strings.get('pomodoroDoneTitle')
          : strings.get('breakDoneTitle'),
      body: wasFocus
          ? strings.get('pomodoroDoneBody')
          : strings.get('breakDoneBody'),
    );
    notifyListeners();
  }

  Future<void> _advancePhase({required bool recordStats}) async {
    if (_currentPhase == PomodoroPhase.focus) {
      if (recordStats) {
        final todayKey = _todayKey();
        final baseSessions =
            _todayStats.dateKey == todayKey ? _todayStats.completedSessions : 0;
        final baseMinutes =
            _todayStats.dateKey == todayKey ? _todayStats.totalFocusMinutes : 0;
        _todayStats = PomodoroStats(
          dateKey: todayKey,
          completedSessions: baseSessions + 1,
          totalFocusMinutes: baseMinutes + _pomodoroSettings.focusMinutes,
        );
        await _storage.saveTodayStats(_todayStats);
      }

      if (_currentSessionIndex >= _pomodoroSettings.sessionsBeforeLongBreak) {
        _currentPhase = PomodoroPhase.longBreak;
      } else {
        _currentPhase = PomodoroPhase.shortBreak;
      }
    } else {
      if (_currentPhase == PomodoroPhase.longBreak) {
        _currentSessionIndex = 1;
      } else {
        _currentSessionIndex++;
      }
      _currentPhase = PomodoroPhase.focus;
    }

    _remainingSeconds = totalPhaseSeconds;
  }

  Future<void> updatePomodoroSettings(PomodoroSettings newSettings) async {
    _pomodoroSettings = newSettings;
    await _storage.savePomodoroSettings(newSettings);
    _timer?.cancel();
    _isTimerRunning = false;
    _currentPhase = PomodoroPhase.focus;
    _currentSessionIndex = 1;
    _remainingSeconds = newSettings.focusMinutes * 60;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
