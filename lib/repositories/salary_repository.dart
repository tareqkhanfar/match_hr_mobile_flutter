import '../services/erpnext_api_service.dart';
import '../models/salary_slip_model.dart';

class SalaryRepository {
  final ErpNextApiService _api = ErpNextApiService();

  Future<List<SalarySlipModel>> getSalarySlips(String employeeId) async {
    final list = await _api.getList(
      'Salary Slip',
      fields: ['name', 'posting_date', 'net_pay', 'gross_pay', 'total_deduction', 'status'],
      filters: [['employee', '=', employeeId]],
      orderBy: 'posting_date desc',
      limitPageLength: 12,
    );
    return list.map((e) => SalarySlipModel.fromJson(e)).toList();
  }
}
