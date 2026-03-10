class SalarySlipModel {
  final String id;
  final String? postingDate;
  final double netPay;
  final double grossPay;
  final double totalDeduction;
  final String status;

  const SalarySlipModel({
    required this.id,
    this.postingDate,
    required this.netPay,
    required this.grossPay,
    required this.totalDeduction,
    required this.status,
  });

  factory SalarySlipModel.fromJson(Map<String, dynamic> json) => SalarySlipModel(
    id: json['name'] ?? '',
    postingDate: json['posting_date'],
    netPay: double.tryParse(json['net_pay']?.toString() ?? '0') ?? 0,
    grossPay: double.tryParse(json['gross_pay']?.toString() ?? '0') ?? 0,
    totalDeduction: double.tryParse(json['total_deduction']?.toString() ?? '0') ?? 0,
    status: json['status'] ?? 'Draft',
  );
}
