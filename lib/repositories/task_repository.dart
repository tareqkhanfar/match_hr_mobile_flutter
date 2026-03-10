import '../services/erpnext_api_service.dart';
import '../models/task_model.dart';

class TaskRepository {
  final ErpNextApiService _api = ErpNextApiService();

  Future<List<TaskModel>> getMyTasks(String employeeId) async {
    final list = await _api.getList(
      'Task',
      fields: ['name', 'subject', 'status', 'priority', 'exp_end_date', 'project', 'description'],
      filters: [['_assign', 'like', '%$employeeId%']],
      orderBy: 'modified desc',
      limitPageLength: 30,
    );
    return list.map((e) => TaskModel.fromJson(e)).toList();
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    await _api.updateDoc('Task', taskId, {'status': status});
  }
}
