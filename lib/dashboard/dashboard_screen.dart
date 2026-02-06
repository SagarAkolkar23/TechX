import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_providers.dart';
import '../providers/task_providers.dart';
import '../providers/theme_providers.dart';
import '../utils/validators.dart';
import 'task_model.dart';
import 'task_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final tasksAsync = ref.watch(taskControllerProvider);
    final theme = Theme.of(context);

    ref.listen(authControllerProvider, (prev, next) {
      next.whenOrNull(
        error: (e, _) => _showSnack(context, 'Auth error: $e'),
      );
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back!',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              user?.email ?? 'Mini TaskHub',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () =>
                ref.read(themeModeProvider.notifier).toggleLightDark(),
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
              child: Text(
                (user?.email ?? 'M').substring(0, 1).toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddTaskSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: user == null
          ? const Center(child: Text('Not logged in'))
          : tasksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorState(
                message: 'Failed to load tasks.\n$e',
                onRetry: () => ref.invalidate(taskControllerProvider),
              ),
              data: (tasks) {
                final completed =
                    tasks.where((t) => t.isCompleted).toList(growable: false);
                final ongoing =
                    tasks.where((t) => !t.isCompleted).toList(growable: false);

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(taskControllerProvider),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: tasks.isEmpty
                        ? ListView(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.all(20),
                            children: [
                              const SizedBox(height: 24),
                              _StatsHeader(
                                total: tasks.length,
                                completed: completed.length,
                              ),
                              const SizedBox(height: 40),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.fact_check_outlined,
                                      size: 64,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'No tasks yet',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Tap the yellow “+” button to create your first task.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView(
                            key: ValueKey('list_${tasks.length}'),
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            children: [
                              _StatsHeader(
                                total: tasks.length,
                                completed: completed.length,
                              ),
                              const SizedBox(height: 24),
                              if (ongoing.isNotEmpty) ...[
                                _SectionHeader(
                                  title: 'Ongoing Tasks',
                                  count: ongoing.length,
                                ),
                                const SizedBox(height: 8),
                                ...ongoing.map(
                                  (task) => _buildDismissibleTask(
                                    context: context,
                                    ref: ref,
                                    task: task,
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                              if (completed.isNotEmpty) ...[
                                _SectionHeader(
                                  title: 'Completed',
                                  count: completed.length,
                                ),
                                const SizedBox(height: 8),
                                ...completed.map(
                                  (task) => _buildDismissibleTask(
                                    context: context,
                                    ref: ref,
                                    task: task,
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildDismissibleTask({
    required BuildContext context,
    required WidgetRef ref,
    required TaskModel task,
  }) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Delete task?'),
                content: Text('“${task.title}”'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) async {
        try {
          await ref.read(taskControllerProvider.notifier).deleteTask(task);
        } catch (e) {
          _showSnack(context, 'Delete failed: $e');
        }
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: task.id.startsWith('pending-') ? 0.65 : 1,
        child: TaskTile(
          task: task,
          onToggle: (v) async {
            final value = v ?? false;
            try {
              await ref
                  .read(taskControllerProvider.notifier)
                  .toggleCompleted(task, value);
            } catch (e) {
              _showSnack(context, 'Update failed: $e');
            }
          },
          onDelete: () async {
            try {
              await ref.read(taskControllerProvider.notifier).deleteTask(task);
            } catch (e) {
              _showSnack(context, 'Delete failed: $e');
            }
          },
          onEdit: () => _openEditDialog(context, ref, task),
        ),
      ),
    );
  }

  Future<void> _openAddTaskSheet(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add task',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: Validators.title,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.pop(context, controller.text.trim());
                    }
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) {
                        Navigator.pop(context, controller.text.trim());
                      }
                    },
                    child: const Text('Add'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == null) return;
    try {
      await ref.read(taskControllerProvider.notifier).addTask(result);
    } catch (e) {
      _showSnack(context, 'Add failed: $e');
    }
  }

  Future<void> _openEditDialog(
    BuildContext context,
    WidgetRef ref,
    TaskModel task,
  ) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: task.title);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit task'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Title'),
            validator: Validators.title,
            autofocus: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null || result == task.title) return;
    try {
      await ref.read(taskControllerProvider.notifier).editTitle(task, result);
    } catch (e) {
      _showSnack(context, 'Edit failed: $e');
    }
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

class _StatsHeader extends StatelessWidget {
  const _StatsHeader({
    required this.total,
    required this.completed,
  });

  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = total - completed;
    final progress = total == 0 ? 0.0 : completed / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Today\'s Overview',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$completed completed · $remaining remaining',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Total Tasks'),
                Text(
                  '$total',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          '$count',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: Colors.white70, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}


