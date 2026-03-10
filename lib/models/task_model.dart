class TaskModel {
  final String id;
  final String subject;
  final String status;
  final String? priority;
  final String? expEndDate;
  final String? project;
  final String? description;

  const TaskModel({
    required this.id,
    required this.subject,
    required this.status,
    this.priority,
    this.expEndDate,
    this.project,
    this.description,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
    id: json['name'] ?? '',
    subject: json['subject'] ?? '',
    status: json['status'] ?? 'Open',
    priority: json['priority'],
    expEndDate: json['exp_end_date'],
    project: json['project'],
    description: json['description'],
  );
}
