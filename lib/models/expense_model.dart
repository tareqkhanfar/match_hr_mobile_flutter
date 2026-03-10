class ExpenseClaimModel {
  final String id;
  final String? postingDate;
  final double totalClaimedAmount;
  final String status;
  final String approvalStatus;
  final String? expenseType;

  const ExpenseClaimModel({
    required this.id,
    this.postingDate,
    required this.totalClaimedAmount,
    required this.status,
    required this.approvalStatus,
    this.expenseType,
  });

  factory ExpenseClaimModel.fromJson(Map<String, dynamic> json) => ExpenseClaimModel(
    id: json['name'] ?? '',
    postingDate: json['posting_date'],
    totalClaimedAmount: double.tryParse(json['total_claimed_amount']?.toString() ?? '0') ?? 0,
    status: json['status'] ?? 'Draft',
    approvalStatus: json['approval_status'] ?? 'Draft',
    expenseType: json['expense_type'],
  );
}
