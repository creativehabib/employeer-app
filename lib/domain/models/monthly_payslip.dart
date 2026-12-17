class PayslipLineItem {
  const PayslipLineItem({
    required this.label,
    required this.amount,
    this.note,
  });

  final String label;
  final double amount;
  final String? note;
}

class MonthlyPayslip {
  const MonthlyPayslip({
    required this.monthDate,
    required this.basicSalary,
    required this.houseRentAllowance,
    required this.houseRentPercent,
    required this.medicalAllowance,
    required this.educationAllowance,
    required this.tiffinAllowance,
    this.mobileAllowance = 0,
    required this.specialBenefitAllowance,
    required this.otherAllowance,
    required this.deductionLines,
    required this.loanLines,
    required this.isNextMonthProjection,
  });

  final DateTime monthDate;
  final double basicSalary;
  final double houseRentAllowance;
  final double houseRentPercent;
  final double medicalAllowance;
  final double educationAllowance;
  final double tiffinAllowance;
  final double mobileAllowance;
  final double specialBenefitAllowance;
  final double otherAllowance;
  final List<PayslipLineItem> deductionLines;
  final List<PayslipLineItem> loanLines;
  final bool isNextMonthProjection;

  double get grossSalary =>
      basicSalary +
      houseRentAllowance +
      medicalAllowance +
      educationAllowance +
      tiffinAllowance +
      mobileAllowance +
      specialBenefitAllowance +
      otherAllowance;

  double get totalStandardDeductions =>
      deductionLines.fold(0, (sum, item) => sum + item.amount);

  double get totalLoanDeductions =>
      loanLines.fold(0, (sum, item) => sum + item.amount);

  double get totalDeductions => totalStandardDeductions + totalLoanDeductions;

  double get netSalary => grossSalary - totalDeductions;
}
