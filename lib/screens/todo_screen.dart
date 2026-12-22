import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';
import '../models/todo_item.dart';
import '../providers/app_provider.dart';

class TodoScreen extends StatelessWidget {
  const TodoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final s = provider.strings;
    final todos = provider.filteredTodos;
    final total = provider.totalTodosCount;
    final completed = provider.completedTodosCount;
    final progress = total == 0 ? 0.0 : completed / total;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.get('tasksProgress'),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                      Text(
                        '$completed / $total',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                    ),
                  ),
                  if (completed > 0) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: provider.clearCompletedTodos,
                        icon: const Icon(Icons.cleaning_services_outlined,
                            size: 16),
                        label: Text(s.get('clearCompleted')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(s.get('filterAll')),
                  selected: provider.todoFilter == TodoFilter.all,
                  onSelected: (_) => provider.setTodoFilter(TodoFilter.all),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(s.get('filterPending')),
                  selected: provider.todoFilter == TodoFilter.pending,
                  onSelected: (_) => provider.setTodoFilter(TodoFilter.pending),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(s.get('filterCompleted')),
                  selected: provider.todoFilter == TodoFilter.completed,
                  onSelected: (_) =>
                      provider.setTodoFilter(TodoFilter.completed),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (todos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.checklist_rounded,
                    size: 64,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.get('noTodos'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.get('noTodosHint'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...todos.map(
              (todo) => _TodoCard(
                todo: todo,
                strings: s,
                onToggle: () => provider.toggleTodo(todo.id),
                onDelete: () => provider.deleteTodo(todo.id),
                onEdit: () => _openTodoSheet(context, existing: todo),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTodoSheet(context),
        icon: const Icon(Icons.add_task),
        label: Text(s.get('addTodo')),
      ),
    );
  }

  Future<void> _openTodoSheet(
    BuildContext context, {
    TodoItem? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _TodoFormSheet(existing: existing),
    );
  }
}

class _TodoCard extends StatelessWidget {
  final TodoItem todo;
  final AppStrings strings;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _TodoCard({
    required this.todo,
    required this.strings,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  Color _priorityColor(BuildContext context) {
    return switch (todo.priority) {
      TodoPriority.high => Colors.red.shade600,
      TodoPriority.medium => Colors.orange.shade600,
      TodoPriority.low => Colors.green.shade600,
    };
  }

  String _priorityLabel() {
    return switch (todo.priority) {
      TodoPriority.high => strings.get('priorityHigh'),
      TodoPriority.medium => strings.get('priorityMedium'),
      TodoPriority.low => strings.get('priorityLow'),
    };
  }

  String _categoryLabel() {
    return switch (todo.category) {
      TodoCategory.study => strings.get('catStudy'),
      TodoCategory.work => strings.get('catWork'),
      TodoCategory.personal => strings.get('catPersonal'),
      TodoCategory.health => strings.get('catHealth'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pColor = _priorityColor(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Checkbox(
                value: todo.isCompleted,
                onChanged: (_) => onToggle(),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todo.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration: todo.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: todo.isCompleted
                                ? cs.onSurfaceVariant
                                : cs.onSurface,
                          ),
                    ),
                    if (todo.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        todo.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: pColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _priorityLabel(),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: pColor,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: cs.secondaryContainer.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _categoryLabel(),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: cs.onSecondaryContainer,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: cs.error,
                onPressed: onDelete,
                tooltip: strings.get('delete'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodoFormSheet extends StatefulWidget {
  final TodoItem? existing;

  const _TodoFormSheet({this.existing});

  @override
  State<_TodoFormSheet> createState() => _TodoFormSheetState();
}

class _TodoFormSheetState extends State<_TodoFormSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late TodoPriority _priority;
  late TodoCategory _category;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _descController = TextEditingController(text: e?.description ?? '');
    _priority = e?.priority ?? TodoPriority.medium;
    _category = e?.category ?? TodoCategory.study;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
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

    if (widget.existing == null) {
      await provider.addTodo(
        title: title,
        description: _descController.text,
        priority: _priority,
        category: _category,
      );
    } else {
      await provider.updateTodo(
        widget.existing!.copyWith(
          title: title,
          description: _descController.text.trim(),
          priority: _priority,
          category: _category,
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
              widget.existing == null ? s.get('addTodo') : s.get('editTodo'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: s.get('todoTitleLabel'),
                hintText: s.get('todoTitleHint'),
                prefixIcon: const Icon(Icons.task_alt),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: s.get('todoDescLabel'),
                prefixIcon: const Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Text(s.get('priority'),
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<TodoPriority>(
              segments: [
                ButtonSegment(
                    value: TodoPriority.low, label: Text(s.get('priorityLow'))),
                ButtonSegment(
                    value: TodoPriority.medium,
                    label: Text(s.get('priorityMedium'))),
                ButtonSegment(
                    value: TodoPriority.high,
                    label: Text(s.get('priorityHigh'))),
              ],
              selected: {_priority},
              onSelectionChanged: (val) =>
                  setState(() => _priority = val.first),
            ),
            const SizedBox(height: 16),
            Text(s.get('category'),
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: TodoCategory.values.map((cat) {
                final label = switch (cat) {
                  TodoCategory.study => s.get('catStudy'),
                  TodoCategory.work => s.get('catWork'),
                  TodoCategory.personal => s.get('catPersonal'),
                  TodoCategory.health => s.get('catHealth'),
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: _category == cat,
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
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
