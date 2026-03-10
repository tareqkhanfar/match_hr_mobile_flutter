import '../services/erpnext_api_service.dart';
import '../models/leave_models.dart';

class LeaveRepository {
  final ErpNextApiService _api = ErpNextApiService();

  Future<List<LeaveApplicationModel>> getLeaveApplications(String employeeId) async {
    final list = await _api.getList(
      'Leave Application',
      fields: ['name', 'leave_type', 'from_date', 'to_date', 'total_leave_days', 'status', 'description', 'posting_date'],
      filters: [['employee', '=', employeeId]],
      orderBy: 'posting_date desc',
      limitPageLength: 30,
    );
    return list.map((e) => LeaveApplicationModel.fromJson(e)).toList();
  }

  Future<List<LeaveAllocationModel>> getLeaveAllocations(String employeeId) async {
    final list = await _api.getList(
      'Leave Allocation',
      fields: ['name', 'leave_type', 'total_leaves_allocated', 'new_leaves_allocated', 'unused_leaves'],
      filters: [
        ['employee', '=', employeeId],
        ['docstatus', '=', 1],
      ],
      limitPageLength: 20,
    );
    return list.map((e) => LeaveAllocationModel.fromJson(e)).toList();
  }

  Future<List<String>> getLeaveTypes() async => _api.getLeaveTypes();

  Future<void> applyLeave({
    required String employeeId,
    required String leaveType,
    required String fromDate,
    required String toDate,
    required bool halfDay,
    required String description,
  }) async {
    await _api.createDoc('Leave Application', {
      'employee': employeeId,
      'leave_type': leaveType,
      'from_date': fromDate,
      'to_date': toDate,
      'half_day': halfDay ? 1 : 0,
      'description': description,
      'status': 'Open',
    });
  }
}
