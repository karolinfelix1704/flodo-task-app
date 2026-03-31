import 'package:dio/dio.dart';
import '../models/task.dart';

class ApiService {
  static const String _base = 'http://localhost:8000';
  // Android emulator
  // Use 'http://localhost:8000' for web/desktop/iOS simulator

  final Dio _dio = Dio(BaseOptions(
    baseUrl: _base,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<List<Task>> getTasks({String? search, TaskStatus? status}) async {
    final params = <String, dynamic>{};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (status != null) params['status_filter'] = status.label;

    final response = await _dio.get('/tasks', queryParameters: params);
    return (response.data as List).map((e) => Task.fromJson(e)).toList();
  }

  Future<Task> createTask(Task task) async {
    final response = await _dio.post('/tasks', data: task.toJson());
    return Task.fromJson(response.data);
  }

  Future<Task> updateTask(Task task) async {
    final response = await _dio.put('/tasks/${task.id}', data: task.toJson());
    return Task.fromJson(response.data);
  }

  Future<void> deleteTask(int id) async {
    await _dio.delete('/tasks/$id');
  }

  Future<void> reorderTasks(List<Task> tasks) async {
    final payload = {
      'tasks': tasks
          .asMap()
          .entries
          .map((e) => {'id': e.value.id, 'order_index': e.key})
          .toList(),
    };
    await _dio.patch('/tasks/reorder', data: payload);
  }
}
