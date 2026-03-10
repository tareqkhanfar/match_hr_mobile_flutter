import '../services/erpnext_api_service.dart';
import '../models/attendance_model.dart';

class AttendanceRepository {
  final ErpNextApiService _api = ErpNextApiService();

  Future<List<AttendanceModel>> getMonthlyAttendance(String employeeId, String monthStart) async {
    final list = await _api.getList(
      'Attendance',
      fields: ['name', 'status', 'attendance_date'],
      filters: [
        ['employee', '=', employeeId],
        ['attendance_date', '>=', monthStart],
      ],
      orderBy: 'attendance_date desc',
      limitPageLength: 31,
    );
    return list.map((e) => AttendanceModel.fromJson(e)).toList();
  }

  Future<AttendanceModel?> getTodayAttendance(String employeeId, String today) async {
    final list = await _api.getList(
      'Attendance',
      fields: ['name', 'status', 'attendance_date'],
      filters: [
        ['employee', '=', employeeId],
        ['attendance_date', '=', today],
      ],
      limitPageLength: 1,
    );
    if (list.isEmpty) return null;
    return AttendanceModel.fromJson(list[0]);
  }

  Future<void> checkIn(String employeeId, String logType) async {
    await _api.createDoc('Employee Checkin', {
      'employee': employeeId,
      'log_type': logType,
      'time': DateTime.now().toIso8601String(),
    });
  }

  Map<String, int> buildSummary(List<AttendanceModel> records) {
    final summary = <String, int>{'Present': 0, 'Absent': 0, 'On Leave': 0, 'Half Day': 0};
    for (final r in records) {
      summary[r.status] = (summary[r.status] ?? 0) + 1;
    }
    return summary;
  }
}
