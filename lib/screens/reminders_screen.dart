import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';
import '../models/reminder_item.dart';
import '../providers/app_provider.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final s = provider.strings;
    final reminders = provider.reminders;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (!provider.hasNotificationPermission)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.get('permissionBanner'),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: provider.requestPermissions,
                      icon: const Icon(Icons.security),
                      label: Text(s.get('grantPermission')),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.get('remindersTitle'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await provider.sendTestAlarm();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.get('testAlarmSent'))),
                    );
                  }
                },
                icon: const Icon(Icons.alarm, size: 18),
                label: Text(s.get('testAlarm')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (reminders.isEmpty)
            _EmptyState(
              icon: Icons.alarm_add_outlined,
              title: s.get('noReminders'),
              subtitle: s.get('noRemindersHint'),
            )
          else
            ...reminders.map(
              (reminder) => _ReminderCard(
                reminder: reminder,
                strings: s,
                onToggle: () => provider.toggleReminder(reminder.id),
                onDelete: () => provider.deleteReminder(reminder.id),
                onEdit: () => _openReminderSheet(context, existing: reminder),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openReminderSheet(context),
        icon: const Icon(Icons.add_alarm),
        label: Text(s.get('addReminder')),
      ),
    );
  }

  Future<void> _openReminderSheet(
    BuildContext context, {
    ReminderItem? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReminderFormSheet(existing: existing),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ReminderItem reminder;
  final AppStrings strings;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ReminderCard({
    required this.reminder,
    required this.strings,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  String _formatDateTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12
        ? (strings.isArabic ? 'م' : 'PM')
        : (strings.isArabic ? 'ص' : 'AM');
    return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} • $hour:$min $period';
  }

  String _repeatLabel(ReminderRepeat mode) {
    return switch (mode) {
      ReminderRepeat.none => strings.get('repeatNone'),
      ReminderRepeat.daily => strings.get('repeatDaily'),
      ReminderRepeat.weekly => strings.get('repeatWeekly'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isPast = reminder.repeatMode == ReminderRepeat.none &&
        reminder.scheduledAt.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: reminder.isEnabled
                      ? cs.primaryContainer
                      : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  reminder.soundAsAlarm
                      ? Icons.alarm_on
                      : Icons.notifications_active_outlined,
                  color: reminder.isEnabled
                      ? cs.onPrimaryContainer
                      : cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration:
                                isPast ? TextDecoration.lineThrough : null,
                          ),
                    ),
                    if (reminder.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        reminder.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _Badge(
                          icon: Icons.schedule,
                          label: _formatDateTime(reminder.scheduledAt),
                        ),
                        _Badge(
                          icon: Icons.repeat,
                          label: _repeatLabel(reminder.repeatMode),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Switch(
                    value: reminder.isEnabled,
                    onChanged: (_) => onToggle(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: cs.error,
                    onPressed: onDelete,
                    tooltip: strings.get('delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Badge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _ReminderFormSheet extends StatefulWidget {
  final ReminderItem? existing;

  const _ReminderFormSheet({this.existing});

  @override
  State<_ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends State<_ReminderFormSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late DateTime _selectedDateTime;
  late ReminderRepeat _repeatMode;
  late bool _soundAsAlarm;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _noteController = TextEditingController(text: e?.note ?? '');
    _selectedDateTime =
        e?.scheduledAt ?? DateTime.now().add(const Duration(minutes: 10));
    _repeatMode = e?.repeatMode ?? ReminderRepeat.none;
    _soundAsAlarm = e?.soundAsAlarm ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDateTime.hour,
        _selectedDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        _selectedDateTime.year,
        _selectedDateTime.month,
        _selectedDateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    final s = provider.strings;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.get('titleRequired'))),
      );
      return;
    }

    if (_repeatMode == ReminderRepeat.none &&
        _selectedDateTime.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.get('pastTimeWarning'))),
      );
      return;
    }

    if (widget.existing == null) {
      await provider.addReminder(
        title: title,
        note: _noteController.text,
        scheduledAt: _selectedDateTime,
        repeatMode: _repeatMode,
        soundAsAlarm: _soundAsAlarm,
      );
    } else {
      await provider.updateReminder(
        widget.existing!.copyWith(
          title: title,
          note: _noteController.text.trim(),
          scheduledAt: _selectedDateTime,
          repeatMode: _repeatMode,
          soundAsAlarm: _soundAsAlarm,
          isEnabled: true,
        ),
      );
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppProvider>().strings;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? s.get('addReminder')
                  : s.get('editReminder'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: s.get('reminderTitleLabel'),
                hintText: s.get('reminderTitleHint'),
                prefixIcon: const Icon(Icons.edit_notifications_outlined),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: s.get('reminderNoteLabel'),
                hintText: s.get('reminderNoteHint'),
                prefixIcon: const Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.get('pickDateTime'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      '${_selectedDateTime.year}/${_selectedDateTime.month.toString().padLeft(2, '0')}/${_selectedDateTime.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(
                      TimeOfDay.fromDateTime(_selectedDateTime).format(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              s.get('repeat'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            SegmentedButton<ReminderRepeat>(
              segments: [
                ButtonSegment(
                  value: ReminderRepeat.none,
                  label: Text(s.get('repeatNone')),
                ),
                ButtonSegment(
                  value: ReminderRepeat.daily,
                  label: Text(s.get('repeatDaily')),
                ),
                ButtonSegment(
                  value: ReminderRepeat.weekly,
                  label: Text(s.get('repeatWeekly')),
                ),
              ],
              selected: {_repeatMode},
              onSelectionChanged: (val) {
                setState(() => _repeatMode = val.first);
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.get('alarmStyle')),
              subtitle: Text(s.get('alarmStyleHint')),
              value: _soundAsAlarm,
              onChanged: (val) => setState(() => _soundAsAlarm = val),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.get('cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check),
                    label: Text(s.get('save')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 64, color: cs.primary.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
