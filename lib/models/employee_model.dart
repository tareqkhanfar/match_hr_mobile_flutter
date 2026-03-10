class EmployeeModel {
  final String id;
  final String name;
  final String? designation;
  final String? department;
  final String? company;
  final String? image;
  final String? dateOfJoining;
  final String? status;

  const EmployeeModel({
    required this.id,
    required this.name,
    this.designation,
    this.department,
    this.company,
    this.image,
    this.dateOfJoining,
    this.status,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> json) => EmployeeModel(
    id: json['name'] ?? '',
    name: json['employee_name'] ?? '',
    designation: json['designation'],
    department: json['department'],
    company: json['company'],
    image: json['image'],
    dateOfJoining: json['date_of_joining'],
    status: json['status'],
  );

  Map<String, dynamic> toJson() => {
    'name': id,
    'employee_name': name,
    'designation': designation,
    'department': department,
    'company': company,
    'image': image,
    'date_of_joining': dateOfJoining,
    'status': status,
  };
}
