import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/pomodoro_settings.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  String _formatSeconds(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final s = provider.strings;
    final phase = provider.currentPhase;

    final Color phaseColor = switch (phase) {
      PomodoroPhase.focus => AppTheme.pomodoroCoral,
      PomodoroPhase.shortBreak => AppTheme.breakEmerald,
      PomodoroPhase.longBreak => AppTheme.primaryTeal,
    };

    final String phaseLabel = switch (phase) {
      PomodoroPhase.focus => s.get('phaseFocus'),
      PomodoroPhase.shortBreak => s.get('phaseShortBreak'),
      PomodoroPhase.longBreak => s.get('phaseLongBreak'),
    };

    final totalSessions = provider.pomodoroSettings.sessionsBeforeLongBreak;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.get('pomodoroTitle'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              IconButton.outlined(
                onPressed: () => _openSettingsDialog(context, provider),
                icon: const Icon(Icons.tune),
                tooltip: s.get('pomodoroSettings'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Phase Badge + Session Indicator
          Center(
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    phaseLabel,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: phaseColor,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${s.get('session')} ${provider.currentSessionIndex} ${s.get('of')} $totalSessions',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(totalSessions, (i) {
                    final active = i + 1 <= provider.currentSessionIndex;
                    return Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? phaseColor
                            : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Circular Timer
          Center(
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: provider.phaseProgress.clamp(0.0, 1.0),
                    strokeWidth: 14,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    color: phaseColor,
                    strokeCap: StrokeCap.round,
                  ),
                  Center(
                    child: Text(
                      _formatSeconds(provider.remainingSeconds),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: provider.resetTimer,
                icon: const Icon(Icons.replay),
                tooltip: s.get('reset'),
                iconSize: 26,
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: provider.startOrPauseTimer,
                style: FilledButton.styleFrom(
                  backgroundColor: phaseColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                ),
                icon: Icon(
                  provider.isTimerRunning ? Icons.pause : Icons.play_arrow,
                  size: 26,
                ),
                label: Text(
                  provider.isTimerRunning ? s.get('pause') : s.get('start'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 16),
              IconButton.filledTonal(
                onPressed: provider.skipPhase,
                icon: const Icon(Icons.skip_next),
                tooltip: s.get('skip'),
                iconSize: 26,
              ),
            ],
          ),

          const SizedBox(height: 28),

          // Quick Presets
          Text(
            s.get('presets'),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.timer_outlined, size: 18),
                label: Text(s.get('presetClassic')),
                onPressed: () => provider.updatePomodoroSettings(
                  const PomodoroSettings(
                    focusMinutes: 25,
                    shortBreakMinutes: 5,
                    longBreakMinutes: 15,
                  ),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.local_fire_department_outlined,
                    size: 18),
                label: Text(s.get('presetDeep')),
                onPressed: () => provider.updatePomodoroSettings(
                  const PomodoroSettings(
                    focusMinutes: 50,
                    shortBreakMinutes: 10,
                    longBreakMinutes: 20,
                  ),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.bolt_outlined, size: 18),
                label: Text(s.get('presetQuick')),
                onPressed: () => provider.updatePomodoroSettings(
                  const PomodoroSettings(
                    focusMinutes: 15,
                    shortBreakMinutes: 3,
                    longBreakMinutes: 10,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Today's Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.get('todayStats'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.check_circle_outline,
                          color: AppTheme.breakEmerald,
                          value: '${provider.todayStats.completedSessions}',
                          label: s.get('completedSessions'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.hourglass_bottom,
                          color: AppTheme.pomodoroCoral,
                          value:
                              '${provider.todayStats.totalFocusMinutes} ${s.get('minutes')}',
                          label: s.get('focusMinutes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSettingsDialog(
    BuildContext context,
    AppProvider provider,
  ) async {
    final s = provider.strings;
    var focus = provider.pomodoroSettings.focusMinutes;
    var shortBreak = provider.pomodoroSettings.shortBreakMinutes;
    var longBreak = provider.pomodoroSettings.longBreakMinutes;
    var sessions = provider.pomodoroSettings.sessionsBeforeLongBreak;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(s.get('pomodoroSettings')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperRow(
                label: s.get('focusDuration'),
                value: focus,
                min: 5,
                max: 90,
                step: 5,
                onChanged: (v) => setState(() => focus = v),
              ),
              _StepperRow(
                label: s.get('shortBreakDuration'),
                value: shortBreak,
                min: 1,
                max: 30,
                step: 1,
                onChanged: (v) => setState(() => shortBreak = v),
              ),
              _StepperRow(
                label: s.get('longBreakDuration'),
                value: longBreak,
                min: 5,
                max: 45,
                step: 5,
                onChanged: (v) => setState(() => longBreak = v),
              ),
              _StepperRow(
                label: s.get('sessionsCount'),
                value: sessions,
                min: 2,
                max: 8,
                step: 1,
                onChanged: (v) => setState(() => sessions = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.get('cancel')),
            ),
            FilledButton(
              onPressed: () {
                provider.updatePomodoroSettings(
                  PomodoroSettings(
                    focusMinutes: focus,
                    shortBreakMinutes: shortBreak,
                    longBreakMinutes: longBreak,
                    sessionsBeforeLongBreak: sessions,
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(s.get('save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          IconButton(
            onPressed: value - step >= min ? () => onChanged(value - step) : null,
            icon: const Icon(Icons.remove_circle_outline, size: 20),
          ),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(
            onPressed: value + step <= max ? () => onChanged(value + step) : null,
            icon: const Icon(Icons.add_circle_outline, size: 20),
          ),
        ],
      ),
    );
  }
}
