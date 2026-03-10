class AttendanceModel {
  final String id;
  final String status;
  final String attendanceDate;

  const AttendanceModel({
    required this.id,
    required this.status,
    required this.attendanceDate,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) => AttendanceModel(
    id: json['name'] ?? '',
    status: json['status'] ?? 'Unknown',
    attendanceDate: json['attendance_date'] ?? '',
  );
}
