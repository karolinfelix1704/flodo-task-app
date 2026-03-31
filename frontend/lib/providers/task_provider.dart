import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';
import '../services/api_service.dart';

// ── API service ───────────────────────────────────────────────────────────────

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

// ── Search & filter state ─────────────────────────────────────────────────────

final searchQueryProvider = NotifierProvider<SearchNotifier, String>(SearchNotifier.new);
class SearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

final statusFilterProvider = NotifierProvider<StatusFilterNotifier, TaskStatus?>(StatusFilterNotifier.new);
class StatusFilterNotifier extends Notifier<TaskStatus?> {
  @override
  TaskStatus? build() => null;
  void set(TaskStatus? v) => state = v;
}

// ── Tasks list ────────────────────────────────────────────────────────────────

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);

class TasksNotifier extends AsyncNotifier<List<Task>> {
  ApiService get _api => ref.read(apiServiceProvider);

  @override
  Future<List<Task>> build() => _fetchTasks();

  Future<List<Task>> _fetchTasks() {
    final search = ref.read(searchQueryProvider);
    final status = ref.read(statusFilterProvider);
    return _api.getTasks(search: search, status: status);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchTasks);
  }

  Future<void> createTask(Task task) async {
    final created = await _api.createTask(task);
    state = AsyncData([...state.value ?? [], created]);
  }

  Future<void> updateTask(Task task) async {
    final updated = await _api.updateTask(task);
    state = AsyncData(
      (state.value ?? []).map((t) => t.id == updated.id ? updated : t).toList(),
    );
  }

  Future<void> deleteTask(int id) async {
    await _api.deleteTask(id);
    state = AsyncData(
      (state.value ?? []).where((t) => t.id != id).toList(),
    );
  }

  Future<void> reorder(List<Task> reordered) async {
    state = AsyncData(reordered); // optimistic update
    await _api.reorderTasks(reordered);
  }
}

// ── Draft persistence (SharedPreferences) ────────────────────────────────────

const _draftTitleKey = 'draft_title';
const _draftDescKey = 'draft_desc';

final draftProvider = AsyncNotifierProvider<DraftNotifier, Map<String, String>>(
  DraftNotifier.new,
);

class DraftNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'title': prefs.getString(_draftTitleKey) ?? '',
      'desc': prefs.getString(_draftDescKey) ?? '',
    };
  }

  Future<void> save(String title, String desc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftTitleKey, title);
    await prefs.setString(_draftDescKey, desc);
    state = AsyncData({'title': title, 'desc': desc});
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTitleKey);
    await prefs.remove(_draftDescKey);
    state = const AsyncData({'title': '', 'desc': ''});
  }
}
