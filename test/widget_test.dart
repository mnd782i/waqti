import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waqti/main.dart';
import 'package:waqti/models/pomodoro_settings.dart';
import 'package:waqti/models/todo_item.dart';
import 'package:waqti/providers/app_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('WaqtiApp renders all 3 tabs and switches language',
      (WidgetTester tester) async {
    final provider = AppProvider();
    await provider.init(initNotifications: false);

    await tester.pumpWidget(WaqtiApp(provider: provider));
    await tester.pumpAndSettle();

    // Starts in Arabic
    expect(find.text('وقتي'), findsOneWidget);
    expect(find.text('التذكيرات'), findsOneWidget);
    expect(find.text('المهام'), findsOneWidget);
    expect(find.text('بومودورو'), findsOneWidget);

    // Switch to To-Do tab
    await tester.tap(find.text('المهام'));
    await tester.pumpAndSettle();
    expect(find.text('قائمة مهامك فارغة'), findsOneWidget);

    // Switch to Pomodoro tab
    await tester.tap(find.text('بومودورو'));
    await tester.pumpAndSettle();
    expect(find.text('25:00'), findsOneWidget);

    // Toggle language to English
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Waqti'), findsOneWidget);
    expect(find.text('Pomodoro Timer'), findsOneWidget);
  });

  test('AppProvider manages todos and pomodoro settings', () async {
    final provider = AppProvider();
    await provider.init(initNotifications: false);

    await provider.addTodo(
      title: 'مراجعة الفيزياء',
      priority: TodoPriority.high,
      category: TodoCategory.study,
    );
    expect(provider.totalTodosCount, 1);
    expect(provider.completedTodosCount, 0);

    final todoId = provider.filteredTodos.first.id;
    await provider.toggleTodo(todoId);
    expect(provider.completedTodosCount, 1);

    await provider.clearCompletedTodos();
    expect(provider.totalTodosCount, 0);

    await provider.updatePomodoroSettings(
      const PomodoroSettings(
        focusMinutes: 50,
        shortBreakMinutes: 10,
        longBreakMinutes: 20,
      ),
    );
    expect(provider.remainingSeconds, 50 * 60);

    provider.skipPhase();
    expect(provider.currentPhase, PomodoroPhase.shortBreak);
    expect(provider.remainingSeconds, 10 * 60);
  });
}
