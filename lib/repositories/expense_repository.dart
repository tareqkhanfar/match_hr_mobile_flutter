import '../services/erpnext_api_service.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  final ErpNextApiService _api = ErpNextApiService();

  Future<List<ExpenseClaimModel>> getExpenseClaims(String employeeId) async {
    final list = await _api.getList(
      'Expense Claim',
      fields: ['name', 'posting_date', 'total_claimed_amount', 'status', 'approval_status'],
      filters: [['employee', '=', employeeId]],
      orderBy: 'posting_date desc',
      limitPageLength: 20,
    );
    return list.map((e) => ExpenseClaimModel.fromJson(e)).toList();
  }

  Future<List<String>> getExpenseTypes() async => _api.getExpenseClaimTypes();

  Future<void> createExpenseClaim({
    required String employeeId,
    required String expenseType,
    required double amount,
    required String description,
    required String expenseDate,
  }) async {
    await _api.createDoc('Expense Claim', {
      'employee': employeeId,
      'posting_date': expenseDate,
      'expenses': [
        {
          'expense_type': expenseType,
          'amount': amount,
          'description': description,
          'expense_date': expenseDate,
        }
      ],
    });
  }
}
