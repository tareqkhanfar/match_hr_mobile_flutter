class LeaveApplicationModel {
  final String id;
  final String leaveType;
  final String fromDate;
  final String toDate;
  final double totalLeaveDays;
  final String status;
  final String? description;
  final String? postingDate;

  const LeaveApplicationModel({
    required this.id,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.totalLeaveDays,
    required this.status,
    this.description,
    this.postingDate,
  });

  factory LeaveApplicationModel.fromJson(Map<String, dynamic> json) => LeaveApplicationModel(
    id: json['name'] ?? '',
    leaveType: json['leave_type'] ?? '',
    fromDate: json['from_date'] ?? '',
    toDate: json['to_date'] ?? '',
    totalLeaveDays: double.tryParse(json['total_leave_days']?.toString() ?? '0') ?? 0,
    status: json['status'] ?? 'Open',
    description: json['description'],
    postingDate: json['posting_date'],
  );
}

class LeaveAllocationModel {
  final String id;
  final String leaveType;
  final double totalAllocated;
  final double unusedLeaves;

  double get usedLeaves => totalAllocated - unusedLeaves;

  const LeaveAllocationModel({
    required this.id,
    required this.leaveType,
    required this.totalAllocated,
    required this.unusedLeaves,
  });

  factory LeaveAllocationModel.fromJson(Map<String, dynamic> json) => LeaveAllocationModel(
    id: json['name'] ?? '',
    leaveType: json['leave_type'] ?? '',
    totalAllocated: double.tryParse(json['total_leaves_allocated']?.toString() ?? '0') ?? 0,
    unusedLeaves: double.tryParse(json['unused_leaves']?.toString() ?? '0') ?? 0,
  );
}
