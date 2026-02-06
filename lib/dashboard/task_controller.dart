import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_providers.dart';
import '../services/supabase_service.dart';
import 'task_model.dart';

final class TaskController extends AsyncNotifier<List<TaskModel>> {
  RealtimeChannel? _channel;
  StreamSubscription<AuthState>? _authSub;

  SupabaseClient get _client => SupabaseService.client;

@override
  Future<List<TaskModel>> build() async {
    ref.onDispose(() async {
      _authSub?.cancel();
      _authSub = null;

      final ch = _channel;
      _channel = null;
      if (ch != null) {
        await _client.removeChannel(ch);
      }
    });

    _authSub ??= ref.watch(authStateProvider.stream).listen((_) {
      ref.invalidateSelf();
    });

    final user = ref.watch(currentUserProvider);

    if (user == null) {
      await _disposeRealtime();
      return <TaskModel>[];
    }

    final tasks = await _fetchTasks(user.id);
    await _setupRealtime(user.id);

    return tasks;
  }

  Future<List<TaskModel>> _fetchTasks(String userId) async {
    final rows = await _client
        .from('tasks')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(TaskModel.fromJson)
        .toList(growable: false);
  }

  Future<void> addTask(String title) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final previous = state.valueOrNull ?? const <TaskModel>[];

    try {
      final inserted = await _client
          .from('tasks')
          .insert({
            'title': title,
            'user_id': user.id,
            'is_completed': false,
          })
          .select()
          .single() as Map<String, dynamic>;

      final created = TaskModel.fromJson(inserted);
      state = AsyncData([created, ...previous]);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> deleteTask(TaskModel task) async {
    // Legacy "pending-*" ids were never persisted to Supabase.
    if (task.id.startsWith('pending-')) {
      final previous = state.valueOrNull ?? const <TaskModel>[];
      state = AsyncData(previous.where((t) => t.id != task.id).toList());
      return;
    }

    final previous = state.valueOrNull ?? const <TaskModel>[];
    state = AsyncData(previous.where((t) => t.id != task.id).toList());
    try {
      await _client.from('tasks').delete().eq('id', task.id);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> toggleCompleted(TaskModel task, bool isCompleted) async {
    if (task.id.startsWith('pending-')) {
      final previous = state.valueOrNull ?? const <TaskModel>[];
      state = AsyncData(previous
          .map((t) => t.id == task.id ? t.copyWith(isCompleted: isCompleted) : t)
          .toList());
      return;
    }

    final previous = state.valueOrNull ?? const <TaskModel>[];
    state = AsyncData(previous
        .map((t) => t.id == task.id ? t.copyWith(isCompleted: isCompleted) : t)
        .toList());
    try {
      await _client
          .from('tasks')
          .update({'is_completed': isCompleted}).eq('id', task.id);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> editTitle(TaskModel task, String title) async {
    if (task.id.startsWith('pending-')) {
      final previous = state.valueOrNull ?? const <TaskModel>[];
      state = AsyncData(previous
          .map((t) => t.id == task.id ? t.copyWith(title: title) : t)
          .toList());
      return;
    }

    final previous = state.valueOrNull ?? const <TaskModel>[];
    state = AsyncData(previous
        .map((t) => t.id == task.id ? t.copyWith(title: title) : t)
        .toList());
    try {
      await _client.from('tasks').update({'title': title}).eq('id', task.id);
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> _setupRealtime(String userId) async {
    // Avoid duplicating subscriptions.
    if (_channel != null) return;

    _channel = _client.channel('public:tasks:$userId');

    _channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tasks',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            // Realtime can arrive out of order; simplest robust approach:
            // refetch (still per-user and quick for small datasets).
            unawaited(_refreshFromServer(userId));
          },
        )
        .subscribe();
  }

  Future<void> _refreshFromServer(String userId) async {
    try {
      final latest = await _fetchTasks(userId);
      state = AsyncData(latest);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> _disposeRealtime() async {
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      await _client.removeChannel(ch);
    }
  }


}

