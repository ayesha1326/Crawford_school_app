import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class FeesViewModel extends BaseViewModel {
  Stream<List<FeeStructureModel>> watchFeeStructures() =>
      FinanceRepository.watchFeeStructures();

  Stream<List<FeeInvoiceModel>> watchInvoices({String? studentId}) =>
      FinanceRepository.watchInvoices(studentId: studentId);

  Stream<List<FeePaymentModel>> watchPayments({String? studentId}) =>
      FinanceRepository.watchPayments(studentId: studentId);
}
