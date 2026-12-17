import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/deduction_item.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/models/loan_item.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/domain/models/reminder_item.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';

class EmployeeViewModel extends ChangeNotifier {
  EmployeeViewModel({
    required this._repository,
    required this._profile,
  });

  final EmployeeRepository _repository;

  EmployeeProfile _profile;
  EmployeeProfile get profile => _profile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<DeductionItem> _deductions = [];
  List<DeductionItem> get deductions => List.unmodifiable(_deductions);

  List<LoanItem> _loans = [];
  List<LoanItem> get loans => List.unmodifiable(_loans);

  List<LeaveRecord> _leaves = [];
  List<LeaveRecord> get leaves => List.unmodifiable(_leaves);

  List<ReminderItem> _customReminders = [];
  List<ReminderItem> get customReminders => List.unmodifiable(_customReminders);

  List<EmployeeProfile> _allEmployees = [];
  List<EmployeeProfile> get allEmployees => List.unmodifiable(_allEmployees);
  String? _directoryError;
  String? get directoryError => _directoryError ?? _repository.lastDirectoryError;
  String? get profileSyncError => _repository.lastProfileSyncError;

  AppUpdateInfo? _appUpdateInfo;
  AppUpdateInfo? get appUpdateInfo => _appUpdateInfo;
  bool get hasAppUpdate => _appUpdateInfo?.isUpdateAvailable ?? false;

  StreamSubscription<AppUpdateInfo?>? _appUpdateSub;
  StreamSubscription<EmployeeProfile?>? _profileSub;
  StreamSubscription<List<EmployeeProfile>>? _allEmployeesSub;

  @override
  void dispose() {
    _appUpdateSub?.cancel();
    _profileSub?.cancel();
    _allEmployeesSub?.cancel();
    super.dispose();
  }

  Future<void> loadWorkspace() async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _repository.loadWorkspace(_profile);
      _profile = data.profile;
      _deductions = data.deductions;
      _loans = data.loans;
      _leaves = data.leaves;
      _customReminders = data.customReminders;
      _appUpdateInfo = await _repository.fetchAppUpdateInfo();
      _appUpdateSub?.cancel();
      _appUpdateSub = _repository.watchAppUpdateInfo().listen(
        (info) {
          if (info != null) {
            _appUpdateInfo = info;
            notifyListeners();
          }
        },
        onError: (_) {},
      );
      _profileSub?.cancel();
      _profileSub = _repository.watchEmployeeProfile(_profile.id).listen(
        (remote) {
          if (remote != null) {
            _profile = remote;
            notifyListeners();
          }
        },
        onError: (_) {},
      );
      if (_profile.isAdmin) {
        _allEmployees = await _repository.fetchAllEmployees();
        _directoryError = _repository.lastDirectoryError;
        _subscribeAdminDirectory();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _subscribeAdminDirectory() {
    _allEmployeesSub?.cancel();
    _allEmployeesSub = _repository.watchAllEmployees().listen(
      (list) {
        _allEmployees = list;
        _directoryError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _directoryError = _repository.formatDirectoryError(error);
        notifyListeners();
      },
    );
  }

  Future<void> refreshAppUpdate() async {
    _appUpdateInfo = await _repository.fetchAppUpdateInfo();
    notifyListeners();
  }

  Future<({bool syncedToCloud, String? cloudError})> publishAppUpdate(
    AppUpdateInfo info,
  ) async {
    final result = await _repository.publishAppUpdate(info);
    _appUpdateInfo = info;
    notifyListeners();
    return result;
  }

  Future<void> refreshAdminDirectory() async {
    _allEmployees = await _repository.fetchAllEmployees();
    _directoryError = _repository.lastDirectoryError;
    if (_profile.isAdmin) {
      _subscribeAdminDirectory();
    }
    notifyListeners();
  }

  Future<String?> retryProfileSync() async {
    final err = await _repository.retryProfileSync(_profile);
    notifyListeners();
    return err;
  }

  Future<void> toggleEmployeeActive(EmployeeProfile target) async {
    final updated = target.copyWith(isActive: !target.isActive);
    await adminUpdateEmployee(updated);
  }

  Future<void> adminUpdateEmployee(EmployeeProfile updated) async {
    await _repository.adminUpdateEmployee(updated);
    _allEmployees = _allEmployees
        .map((e) => e.id == updated.id ? updated : e)
        .toList();
    if (updated.id == _profile.id) {
      _profile = updated;
    }
    notifyListeners();
  }

  Future<({bool syncedToCloud, String? cloudError})> updateProfile(
    EmployeeProfile updated,
  ) async {
    _profile = updated;
    final res = await _repository.saveProfile(updated);
    if (_profile.isAdmin) {
      _allEmployees = await _repository.fetchAllEmployees();
    }
    notifyListeners();
    return res;
  }

  // Calculated domain getters
  DateDurationBreakdown get serviceDuration =>
      ServiceCalculator.diffBetween(_profile.joiningDate, DateTime.now());

  RecreationLeaveStatus get recreationLeave =>
      ServiceCalculator.calculateRecreationLeave(_profile);

  RetirementTimeline get retirementTimeline =>
      ServiceCalculator.calculateRetirement(_profile);

  IncrementProjection get nextIncrement =>
      ServiceCalculator.calculateNextIncrement(_profile);

  MonthlyPayslip payslip({bool forNextMonth = false, bool isBn = false}) =>
      ServiceCalculator.buildPayslip(
        profile: _profile,
        deductions: _deductions,
        loans: _loans,
        forNextMonth: forNextMonth,
        isBn: isBn,
      );

  MonthlyPayslip payslipForDate(DateTime date, {bool isBn = false}) =>
      ServiceCalculator.buildPayslip(
        profile: _profile,
        deductions: _deductions,
        loans: _loans,
        now: date,
        isBn: isBn,
      );

  MonthlyPayslip jan2028Payslip({bool isBn = false}) =>
      payslipForDate(DateTime(2028, 1, 1), isBn: isBn);

  MonthlyPayslip get currentMonthPayslip => payslip(forNextMonth: false);
  MonthlyPayslip get nextMonthPayslip => payslip(forNextMonth: true);

  int get casualLeaveUsedThisYear =>
      ServiceCalculator.casualLeaveUsedInYear(_leaves, DateTime.now().year);

  int get casualLeaveRemaining =>
      (_profile.casualLeaveLimit - casualLeaveUsedThisYear)
          .clamp(0, _profile.casualLeaveLimit);

  int get earnedLeaveRemaining =>
      (_profile.earnedLeaveBalanceDays -
              ServiceCalculator.earnedLeaveTaken(_leaves))
          .clamp(0, 10000);

  double get effectiveBasicSalary =>
      ServiceCalculator.effectiveBasicSalary(_profile);

  double get earnedLeaveEncashmentValue =>
      ServiceCalculator.calculateLeaveEncashment(
        basicSalary: effectiveBasicSalary,
        eligibleDays: earnedLeaveRemaining,
      );

  List<ReminderItem> remindersFor({required bool isBn}) {
    final auto = ServiceCalculator.generateAutoReminders(
      profile: _profile,
      loans: _loans,
      isBn: isBn,
    );
    final combined = [...auto, ..._customReminders];
    combined.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return combined;
  }

  List<ReminderItem> get allReminders => remindersFor(isBn: false);

  // Deductions CRUD
  Future<void> addOrUpdateDeduction(DeductionItem item) async {
    final index = _deductions.indexWhere((d) => d.id == item.id);
    if (index >= 0) {
      _deductions[index] = item;
    } else {
      _deductions = [..._deductions, item];
    }
    await _repository.saveDeductions(_profile.id, _deductions);
    notifyListeners();
  }

  Future<void> toggleDeduction(String id) async {
    _deductions = _deductions
        .map((d) => d.id == id ? d.copyWith(isActive: !d.isActive) : d)
        .toList();
    await _repository.saveDeductions(_profile.id, _deductions);
    notifyListeners();
  }

  Future<void> deleteDeduction(String id) async {
    _deductions = _deductions.where((d) => d.id != id).toList();
    await _repository.saveDeductions(_profile.id, _deductions);
    notifyListeners();
  }

  // Loans CRUD
  Future<void> addOrUpdateLoan(LoanItem loan) async {
    final index = _loans.indexWhere((l) => l.id == loan.id);
    if (index >= 0) {
      _loans[index] = loan;
    } else {
      _loans = [..._loans, loan];
    }
    await _repository.saveLoans(_profile.id, _loans);
    notifyListeners();
  }

  Future<void> markLoanInstallmentPaid(String id) async {
    _loans = _loans.map((l) {
      if (l.id != id) return l;
      final nextPaid = (l.paidInstallments + 1).clamp(0, l.totalInstallments);
      return l.copyWith(paidInstallments: nextPaid);
    }).toList();
    await _repository.saveLoans(_profile.id, _loans);
    notifyListeners();
  }

  Future<void> deleteLoan(String id) async {
    _loans = _loans.where((l) => l.id != id).toList();
    await _repository.saveLoans(_profile.id, _loans);
    notifyListeners();
  }

  // Leaves CRUD
  Future<void> addLeaveRecord(LeaveRecord record) async {
    _leaves = [record, ..._leaves];
    await _repository.saveLeaves(_profile.id, _leaves);
    notifyListeners();
  }

  Future<void> deleteLeaveRecord(String id) async {
    _leaves = _leaves.where((l) => l.id != id).toList();
    await _repository.saveLeaves(_profile.id, _leaves);
    notifyListeners();
  }

  // Custom Reminders CRUD
  Future<void> addCustomReminder(ReminderItem item) async {
    _customReminders = [..._customReminders, item];
    await _repository.saveCustomReminders(_profile.id, _customReminders);
    notifyListeners();
  }

  Future<void> toggleCustomReminder(String id) async {
    _customReminders = _customReminders
        .map((r) => r.id == id ? r.copyWith(isCompleted: !r.isCompleted) : r)
        .toList();
    await _repository.saveCustomReminders(_profile.id, _customReminders);
    notifyListeners();
  }

  Future<void> deleteCustomReminder(String id) async {
    _customReminders = _customReminders.where((r) => r.id != id).toList();
    await _repository.saveCustomReminders(_profile.id, _customReminders);
    notifyListeners();
  }

  Map<String, dynamic> getServiceMeta(String section) =>
      _repository.getLocalMeta(_profile.id, section);

  Future<void> saveServiceMeta(
    String section,
    Map<String, dynamic> data,
  ) async {
    await _repository.saveLocalMeta(_profile.id, section, data);
    notifyListeners();
  }

  List<Map<String, dynamic>> getServiceMetaList(String section) =>
      _repository.getLocalMetaList(_profile.id, section);

  Future<void> saveServiceMetaList(
    String section,
    List<Map<String, dynamic>> list,
  ) async {
    await _repository.saveLocalMetaList(_profile.id, section, list);
    notifyListeners();
  }
}
