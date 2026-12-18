import '../../data/services/bd_payscale_data.dart';
import '../models/deduction_item.dart';
import '../models/employee_profile.dart';
import '../models/leave_record.dart';
import '../models/loan_item.dart';
import '../models/monthly_payslip.dart';
import '../models/reminder_item.dart';

class DateDurationBreakdown {
  const DateDurationBreakdown({
    required this.years,
    required this.months,
    required this.days,
    required this.totalDays,
  });

  final int years;
  final int months;
  final int days;
  final int totalDays;
}

class RecreationLeaveStatus {
  const RecreationLeaveStatus({
    required this.anchorDate,
    required this.nextEligibleDate,
    required this.daysRemaining,
    required this.completedCycles,
    required this.isCurrentlyDue,
  });

  final DateTime anchorDate;
  final DateTime nextEligibleDate;
  final int daysRemaining;
  final int completedCycles;
  final bool isCurrentlyDue;
}

class RetirementTimeline {
  const RetirementTimeline({
    required this.prlStartDate,
    required this.finalRetirementDate,
    required this.remainingDuration,
    required this.isRetired,
    required this.isInPrl,
  });

  final DateTime prlStartDate;
  final DateTime finalRetirementDate;
  final DateDurationBreakdown remainingDuration;
  final bool isRetired;
  final bool isInPrl;
}

class IncrementProjection {
  const IncrementProjection({
    required this.currentBasic,
    required this.nextBasic,
    required this.incrementAmount,
    required this.currentStage,
    required this.nextIncrementDate,
    required this.gradeTitleBn,
    required this.gradeTitleEn,
    this.phase3Base2027,
    this.july2027WithIncrement,
  });

  final double currentBasic;
  final double nextBasic;
  final double incrementAmount;
  final int currentStage;
  final DateTime nextIncrementDate;
  final String gradeTitleBn;
  final String gradeTitleEn;
  final double? phase3Base2027;
  final double? july2027WithIncrement;

  String gradeTitle(bool isBn) => isBn ? gradeTitleBn : gradeTitleEn;
}

class ServiceCalculator {
  /// Calculates exact years, months, and days between [from] and [to].
  static DateDurationBreakdown diffBetween(DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    if (!end.isAfter(start)) {
      return const DateDurationBreakdown(
        years: 0,
        months: 0,
        days: 0,
        totalDays: 0,
      );
    }

    var years = end.year - start.year;
    var months = end.month - start.month;
    var days = end.day - start.day;

    if (days < 0) {
      months -= 1;
      final prevMonthEnd = DateTime(end.year, end.month, 0);
      days += prevMonthEnd.day;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    return DateDurationBreakdown(
      years: years,
      months: months,
      days: days,
      totalDays: end.difference(start).inDays,
    );
  }

  /// Adds [years] safely (handling Feb 29 leap years).
  static DateTime addYearsSafe(DateTime date, int years) {
    final targetYear = date.year + years;
    final lastDayOfMonth = DateTime(targetYear, date.month + 1, 0).day;
    final safeDay = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;
    return DateTime(targetYear, date.month, safeDay);
  }

  /// Recreation leave (শ্রান্তি বিনোদন ছুটি) occurs every 3 years from joining date
  /// or from the last availed recreation leave date.
  static RecreationLeaveStatus calculateRecreationLeave(
    EmployeeProfile profile, {
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final anchor = _dateOnly(
      profile.lastRecreationLeaveDate ?? profile.joiningDate,
    );

    var cycles = 0;
    var nextDate = addYearsSafe(anchor, 3);
    while (!nextDate.isAfter(today)) {
      cycles++;
      nextDate = addYearsSafe(anchor, (cycles + 1) * 3);
    }

    // Check if the most recent 3-year cycle just fell within the last 30 days.
    final prevCycleDate = cycles > 0
        ? addYearsSafe(anchor, cycles * 3)
        : nextDate;
    final isDue =
        cycles > 0 && today.difference(prevCycleDate).inDays.abs() <= 30;

    return RecreationLeaveStatus(
      anchorDate: anchor,
      nextEligibleDate: nextDate,
      daysRemaining: nextDate.difference(today).inDays,
      completedCycles: cycles,
      isCurrentlyDue: isDue,
    );
  }

  /// Calculates all past and remaining 3-year Recreation Leave (শ্রান্তি বিনোদন ছুটি)
  /// cycles up to PRL start date so the employee can see every eligible date.
  static ({
    int completedCount,
    int remainingCount,
    List<
      ({
        int cycleNumber,
        DateTime eligibleDate,
        bool isCompleted,
        bool isNext,
        int daysRemaining,
      })
    >
    cycles,
  })
  calculateUpcomingRecreationCycles(EmployeeProfile profile, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final anchor = _dateOnly(
      profile.lastRecreationLeaveDate ?? profile.joiningDate,
    );
    final ret = calculateRetirement(profile, now: today);
    final cutoff = ret.prlStartDate;

    final list =
        <
          ({
            int cycleNumber,
            DateTime eligibleDate,
            bool isCompleted,
            bool isNext,
            int daysRemaining,
          })
        >[];

    var completedCount = 0;
    var remainingCount = 0;
    var markedNext = false;

    for (var i = 1; i <= 25; i++) {
      final cycleDate = addYearsSafe(anchor, i * 3);
      if (cycleDate.isAfter(cutoff)) break;
      final isCompleted = !cycleDate.isAfter(today);
      final isNext = !isCompleted && !markedNext;
      if (isNext) markedNext = true;
      if (isCompleted) {
        completedCount++;
      } else {
        remainingCount++;
      }
      list.add((
        cycleNumber: i,
        eligibleDate: cycleDate,
        isCompleted: isCompleted,
        isNext: isNext,
        daysRemaining: cycleDate.difference(today).inDays,
      ));
    }

    return (
      completedCount: completedCount,
      remainingCount: remainingCount,
      cycles: list,
    );
  }

  /// Calculates PRL start (1 year prior) and Final Retirement date based on DOB
  /// and [EmployeeProfile.retirementAge] (default 59, or 60 / custom).
  static RetirementTimeline calculateRetirement(
    EmployeeProfile profile, {
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final birthdayAtRetirement = addYearsSafe(
      _dateOnly(profile.dateOfBirth),
      profile.retirementAge,
    );
    // Bangladesh govt rule: retirement takes effect the day before reaching 59/60.
    final finalDate = birthdayAtRetirement.subtract(const Duration(days: 1));
    final prlDate = addYearsSafe(finalDate, -1);

    final isRetired = !today.isBefore(finalDate);
    final isInPrl = !isRetired && !today.isBefore(prlDate);
    final remaining = diffBetween(today, finalDate);

    return RetirementTimeline(
      prlStartDate: prlDate,
      finalRetirementDate: finalDate,
      remainingDuration: remaining,
      isRetired: isRetired,
      isInPrl: isInPrl,
    );
  }

  /// Automatically calculates effective basic salary:
  /// - Advances annual stages across passed fiscal years since [profile.createdAt]
  /// - Applies the Bangladesh 9th Pay Scale (2026-2028) phased implementation
  ///   timeline (Phase 1: Jul 2026, Phase 2: Jan 2027, Phase 3: Jul 2027).
  static double effectiveBasicSalary(EmployeeProfile profile, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final anchor = _dateOnly(profile.createdAt ?? profile.joiningDate);

    final grade = BdPayScaleData.gradeByNumber(
      profile.payGrade,
      customBasic: profile.basicSalary,
      customRate: profile.customIncrementRate,
    );

    var incrementsCount = 0;
    if (today.isAfter(anchor)) {
      if (profile.organizationType == OrganizationType.private) {
        for (var y = anchor.year; y <= today.year; y++) {
          final anniv = DateTime(
            y,
            profile.joiningDate.month,
            profile.joiningDate.day,
          );
          if (anniv.isAfter(anchor) && !anniv.isAfter(today)) {
            incrementsCount++;
          }
        }
      } else {
        for (var y = anchor.year; y <= today.year; y++) {
          final july1 = DateTime(y, 7, 1);
          if (july1.isAfter(anchor) && !july1.isAfter(today)) {
            incrementsCount++;
          }
        }
      }
    }

    var base2015 = profile.basicSalary;
    if (profile.organizationType == OrganizationType.private ||
        profile.payGrade <= 0) {
      for (var i = 0; i < incrementsCount; i++) {
        final next = grade.nextBasicAfter(base2015);
        if (next <= base2015) break;
        base2015 = next;
      }
      return base2015;
    }

    // Registered before Jul 1, 2026: before Phase 1 use 2015 July steps;
    // from Phase 1 onward apply iBAS++ (when pre2026Basic is set) or phased rollout.
    if (anchor.isBefore(DateTime(2026, 7, 1))) {
      for (var i = 0; i < incrementsCount; i++) {
        final next = grade.nextBasicAfter(base2015);
        if (next <= base2015) break;
        base2015 = next;
      }
      if (profile.pre2026Basic == null ||
          profile.pre2026Basic! <= 0 ||
          today.isBefore(DateTime(2026, 7, 1))) {
        return BdPayScaleData.phased2026Breakdown(
          base2015Basic: base2015,
          payGrade: profile.payGrade,
          organizationType: profile.organizationType,
          asOf: today,
          anchorDate: anchor,
          pre2026Basic: profile.pre2026Basic,
        ).effectiveBasic;
      }
    }

    // Registered on/after Jul 1, 2026 (or pre-2026 user with pre2026Basic set):
    if (today.isBefore(DateTime(2027, 7, 1))) {
      return BdPayScaleData.phased2026Breakdown(
        base2015Basic: profile.basicSalary,
        payGrade: profile.payGrade,
        organizationType: profile.organizationType,
        asOf: today,
        anchorDate: anchor,
        pre2026Basic: profile.pre2026Basic,
      ).effectiveBasic;
    }

    // On/after Jul 1, 2027: 100% 9th Pay Scale + July 1 annual increments
    if (!anchor.isBefore(DateTime(2027, 7, 1))) {
      final anchorStage2026 = BdPayScaleData.stageIndex2026For(
        profile.payGrade,
        profile.basicSalary,
      );
      return BdPayScaleData.target2026StageBasic(
        payGrade: profile.payGrade,
        stage1Based: anchorStage2026 + incrementsCount,
      );
    }

    // Count July 1 increments from Jul 1, 2027 onward:
    var jul2027PlusCount = 0;
    for (var y = 2027; y <= today.year; y++) {
      final jul1 = DateTime(y, 7, 1);
      if (jul1.isAfter(anchor) && !jul1.isAfter(today)) {
        jul2027PlusCount++;
      }
    }

    if (profile.pre2026Basic != null && profile.pre2026Basic! > 0) {
      final ibas = BdPayScaleData.calculateIbasFixation(
        payGrade: profile.payGrade,
        basicOn30Jun2026: profile.pre2026Basic!,
      );
      return BdPayScaleData.target2026StageBasic(
        payGrade: profile.payGrade,
        stage1Based: ibas.phase3Stage1Based + jul2027PlusCount,
      );
    }

    final anchorMult = BdPayScaleData.phased2026Multiplier(
      payGrade: profile.payGrade,
      organizationType: profile.organizationType,
      asOf: anchor,
    ).multiplier;
    final inferred2015 = anchorMult > 0
        ? ((profile.basicSalary / anchorMult) / 10).round() * 10.0
        : profile.basicSalary;
    final baseStage = grade.stageIndexFor(inferred2015);
    return BdPayScaleData.target2026StageBasic(
      payGrade: profile.payGrade,
      stage1Based: baseStage + jul2027PlusCount,
    );
  }

  /// Calculates the next Bangladesh Pay Scale step / phased rollout milestone
  /// (Jan 1, 2027 Phase 2 -> Jul 1, 2027 Phase 3 -> Jul 1 annual increment).
  static IncrementProjection calculateNextIncrement(
    EmployeeProfile profile, {
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final currentBasic = effectiveBasicSalary(profile, now: today);
    final grade = BdPayScaleData.gradeByNumber(
      profile.payGrade,
      customBasic: profile.basicSalary,
      customRate: profile.customIncrementRate,
    );

    if (profile.organizationType == OrganizationType.private ||
        profile.payGrade <= 0) {
      final nextBasic = grade.nextBasicAfter(currentBasic);
      final stage = grade.stageIndexFor(currentBasic);
      final candidate = DateTime(
        today.year,
        profile.joiningDate.month,
        profile.joiningDate.day,
      );
      final nextIncDate = candidate.isAfter(today)
          ? candidate
          : DateTime(
              today.year + 1,
              profile.joiningDate.month,
              profile.joiningDate.day,
            );
      return IncrementProjection(
        currentBasic: currentBasic,
        nextBasic: nextBasic,
        incrementAmount: (nextBasic - currentBasic).clamp(0, double.infinity),
        currentStage: stage,
        nextIncrementDate: nextIncDate,
        gradeTitleBn: grade.title(true),
        gradeTitleEn: grade.title(false),
      );
    }

    final jan1_2027 = DateTime(2027, 1, 1);
    final jul1_2027 = DateTime(2027, 7, 1);
    DateTime nextIncDate;
    if (today.isBefore(jan1_2027)) {
      nextIncDate = jan1_2027;
    } else if (today.isBefore(jul1_2027)) {
      nextIncDate = jul1_2027;
    } else {
      final july1ThisYear = DateTime(today.year, 7, 1);
      nextIncDate = july1ThisYear.isAfter(today)
          ? july1ThisYear
          : DateTime(today.year + 1, 7, 1);
    }

    final nextBasic = effectiveBasicSalary(profile, now: nextIncDate);
    final finalNext = nextBasic > currentBasic
        ? nextBasic
        : grade.nextBasicAfter(currentBasic);

    double? phase3Base2027;
    double? july2027WithIncrement;
    if (today.isBefore(jul1_2027)) {
      final preBasic = profile.pre2026Basic;
      if (preBasic != null && preBasic > 0) {
        final ibas = BdPayScaleData.calculateIbasFixation(
          payGrade: profile.payGrade,
          basicOn30Jun2026: preBasic,
        );
        phase3Base2027 = ibas.phase3Jul2027Base;
      } else {
        phase3Base2027 = BdPayScaleData.phased2026Breakdown(
          base2015Basic: profile.basicSalary,
          payGrade: profile.payGrade,
          organizationType: profile.organizationType,
          asOf: jul1_2027,
          anchorDate: _dateOnly(profile.createdAt ?? profile.joiningDate),
        ).fullTargetBasic;
      }
      july2027WithIncrement = effectiveBasicSalary(profile, now: jul1_2027);
    }

    return IncrementProjection(
      currentBasic: currentBasic,
      nextBasic: finalNext,
      incrementAmount: (finalNext - currentBasic).clamp(0, double.infinity),
      currentStage: (profile.pre2026Basic != null && profile.pre2026Basic! > 0)
          ? grade.stageIndexFor(profile.pre2026Basic!)
          : grade.stageIndexFor(profile.basicSalary),
      nextIncrementDate: nextIncDate,
      gradeTitleBn: grade.title(true),
      gradeTitleEn: grade.title(false),
      phase3Base2027: phase3Base2027,
      july2027WithIncrement: july2027WithIncrement,
    );
  }

  /// Builds a monthly payslip for either the current month or next month projection.
  static MonthlyPayslip buildPayslip({
    required EmployeeProfile profile,
    required List<DeductionItem> deductions,
    required List<LoanItem> loans,
    bool forNextMonth = false,
    bool isBn = true,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final targetMonth = forNextMonth
        ? DateTime(reference.year, reference.month + 1, 1)
        : DateTime(reference.year, reference.month, 1);

    final basic = effectiveBasicSalary(profile, now: targetMonth);
    // Until Jan 1, 2028, house rent & secondary allowances remain anchored
    // on the pre-2026 (2015 scale) baseline basic (per 9th Pay Scale phased rules).
    double allowanceBasic = basic;
    if (profile.organizationType != OrganizationType.private &&
        profile.payGrade > 0 &&
        targetMonth.isBefore(DateTime(2028, 1, 1))) {
      if (profile.pre2026Basic != null && profile.pre2026Basic! > 0) {
        allowanceBasic = profile.pre2026Basic!;
      } else {
        final phaseAtTarget = BdPayScaleData.phased2026Multiplier(
          payGrade: profile.payGrade,
          organizationType: profile.organizationType,
          asOf: targetMonth,
        );
        if (phaseAtTarget.multiplier > 0) {
          allowanceBasic =
              ((basic / phaseAtTarget.multiplier) / 10).round() * 10.0;
        }
      }
    }

    final hra = BdPayScaleData.calculateHouseRent(
      basicSalary: allowanceBasic,
      area: profile.postingArea,
      payGrade: profile.payGrade,
      asOf: targetMonth,
      customPercent: profile.houseRentPercent,
    );
    final medical = BdPayScaleData.medicalAllowanceFor(
      configuredAmount: profile.medicalAllowance,
      payGrade: profile.payGrade,
      organizationType: profile.organizationType,
      asOf: targetMonth,
    );
    final mobile = BdPayScaleData.mobileAllowanceFor(
      payGrade: profile.payGrade,
      organizationType: profile.organizationType,
      asOf: targetMonth,
    );
    final eduAllowance = BdPayScaleData.educationAllowance(
      profile.childrenCount,
    );
    final tiffin = profile.organizationType == OrganizationType.private
        ? 0.0
        : BdPayScaleData.tiffinAllowance(profile.payGrade);
    final specialBenefit =
        (profile.organizationType != OrganizationType.private &&
            profile.payGrade > 0 &&
            targetMonth.isBefore(DateTime(2026, 7, 1)))
        ? BdPayScaleData.specialBenefitAllowance(
            basicSalary: allowanceBasic,
            payGrade: profile.payGrade,
            organizationType: profile.organizationType,
          )
        : 0.0;

    final hasManualTaxDeduction = deductions.any(
      (d) =>
          d.isActive &&
          (d.id == 'ded_income_tax_tds' ||
              d.title.toLowerCase().contains('tax') ||
              d.title.contains('আয়কর')),
    );

    final deductionLines = deductions
        .where((d) => d.isActive)
        .map(
          (d) => PayslipLineItem(
            label: d.title,
            amount: (d.computeAmount(basic) * 100).round() / 100.0,
            note: d.valueType == DeductionValueType.percentOfBasic
                ? '${d.value.toStringAsFixed(1)}%'
                : null,
          ),
        )
        .toList();

    if (profile.autoIncomeTax && !hasManualTaxDeduction) {
      final grossForTax =
          basic +
          hra.amount +
          medical +
          eduAllowance +
          tiffin +
          mobile +
          specialBenefit +
          profile.otherAllowance;
      final taxRes = calculateBangladeshIncomeTax(
        monthlyBasic: basic,
        monthlyGross: grossForTax,
        organizationType: profile.organizationType,
        taxFreeThreshold: 400000,
      );
      if (taxRes.monthlyTax > 0) {
        deductionLines.add(
          PayslipLineItem(
            label: isBn ? 'আয়কর (স্বয়ংক্রিয় TDS)' : 'Income Tax (Auto TDS)',
            amount: taxRes.monthlyTax,
            note: isBn
                ? (taxRes.minimumTaxApplied
                      ? 'ন্যূনতম কর'
                      : '${taxRes.effectivePercentOfBasic.toStringAsFixed(1)}%')
                : (taxRes.minimumTaxApplied
                      ? 'Min Tax'
                      : '${taxRes.effectivePercentOfBasic.toStringAsFixed(1)}%'),
          ),
        );
      }
    }

    final loanLines = <PayslipLineItem>[];
    for (final loan in loans) {
      if (!loan.isActive || loan.isCompleted) continue;
      if (forNextMonth && loan.remainingInstallments <= 0) continue;
      final rem = forNextMonth
          ? (loan.remainingInstallments - 1).clamp(0, loan.totalInstallments)
          : loan.remainingInstallments;
      loanLines.add(
        PayslipLineItem(
          label: loan.title,
          amount: loan.monthlyInstallment.roundToDouble(),
          note: isBn
              ? 'বাকি $rem/${loan.totalInstallments} কিস্তি'
              : '$rem/${loan.totalInstallments} EMIs left',
        ),
      );
    }

    return MonthlyPayslip(
      monthDate: targetMonth,
      basicSalary: basic,
      houseRentAllowance: hra.amount,
      houseRentPercent: hra.percent,
      medicalAllowance: medical,
      educationAllowance: eduAllowance,
      tiffinAllowance: tiffin,
      mobileAllowance: mobile,
      specialBenefitAllowance: specialBenefit,
      otherAllowance: profile.otherAllowance,
      deductionLines: deductionLines,
      loanLines: loanLines,
      isNextMonthProjection: forNextMonth,
    );
  }

  /// Counts casual leave days used in [year].
  static int casualLeaveUsedInYear(List<LeaveRecord> records, int year) {
    return records
        .where((r) => r.type == LeaveType.casual && r.startDate.year == year)
        .fold(0, (sum, r) => sum + r.days);
  }

  /// Counts earned leave days taken across all records.
  static int earnedLeaveTaken(List<LeaveRecord> records) {
    return records
        .where((r) => r.type == LeaveType.earned)
        .fold(0, (sum, r) => sum + r.days);
  }

  /// Calculates leave encashment value: (Basic / 30) * min(eligibleDays, maxCapDays).
  static double calculateLeaveEncashment({
    required double basicSalary,
    required int eligibleDays,
    int maxCapDays = 540,
  }) {
    final payableDays = eligibleDays.clamp(0, maxCapDays);
    return (basicSalary / 30.0) * payableDays;
  }

  /// Estimates Bangladesh govt style pension & gratuity lump sum.
  static ({double monthlyPension, double gratuityLumpSum}) estimatePension({
    required double finalBasic,
    required int serviceYears,
  }) {
    final effectiveYears = serviceYears.clamp(5, 25);
    // Standard 25-year service gives 90% of final basic as gross pension;
    // scaled proportionally between 5 and 25 years.
    final pensionPercent = (effectiveYears / 25.0) * 0.90;
    final grossPension = finalBasic * pensionPercent;
    // 50% surrendered at Tk 230 per Taka, remaining 50% as monthly pension.
    final halfPension = grossPension * 0.5;
    final gratuityLumpSum = halfPension * 230.0;
    return (monthlyPension: halfPension, gratuityLumpSum: gratuityLumpSum);
  }

  /// Estimates annual taxable income, Bangladesh standard slab tax, and annual GPF savings.
  static ({double annualGross, double annualTax, double annualGpf})
  estimateAnnualTaxAndGpf({
    required double monthlyBasic,
    required double monthlyGross,
    double gpfPercent = 10.0,
    double taxFreeThreshold = 350000,
  }) {
    final annualGross = monthlyGross * 12;
    final annualGpf = (monthlyBasic * (gpfPercent / 100.0)) * 12;
    var taxable = (annualGross - taxFreeThreshold).clamp(0.0, double.infinity);

    double tax = 0;
    const slabs = [
      (limit: 100000.0, rate: 0.05),
      (limit: 400000.0, rate: 0.10),
      (limit: 500000.0, rate: 0.15),
      (limit: 500000.0, rate: 0.20),
    ];
    for (final s in slabs) {
      if (taxable <= 0) break;
      final portion = taxable < s.limit ? taxable : s.limit;
      tax += portion * s.rate;
      taxable -= portion;
    }
    if (taxable > 0) {
      tax += taxable * 0.25;
    }

    return (
      annualGross: annualGross,
      annualTax: tax.roundToDouble(),
      annualGpf: annualGpf.roundToDouble(),
    );
  }

  /// Projects long-term General Provident Fund (GPF) corpus accumulation
  /// with compound annual interest (default 13% per Bangladesh govt slab)
  /// and estimated annual basic salary growth (default 5% increment).
  static ({double closingBalance, double totalPrincipal, double totalInterest})
  projectGpfFund({
    required double monthlyBasic,
    required int yearsRemaining,
    double gpfPercent = 10.0,
    double currentBalance = 0.0,
    double annualInterestRate = 0.13,
    double annualBasicGrowth = 0.05,
  }) {
    if (yearsRemaining <= 0 || monthlyBasic <= 0 || gpfPercent <= 0) {
      return (
        closingBalance: currentBalance.roundToDouble(),
        totalPrincipal: currentBalance.roundToDouble(),
        totalInterest: 0.0,
      );
    }

    var balance = currentBalance;
    var principal = currentBalance;
    var basic = monthlyBasic;

    for (var y = 0; y < yearsRemaining; y++) {
      final annualContribution = basic * (gpfPercent / 100.0) * 12.0;
      // Monthly equal deposits earn ~half-year average interest in the deposit year
      final interest =
          (balance + (annualContribution * 0.5)) * annualInterestRate;
      principal += annualContribution;
      balance += annualContribution + interest;
      basic *= (1.0 + annualBasicGrowth);
    }

    final totalInterest = (balance - principal).clamp(0.0, double.infinity);
    return (
      closingBalance: balance.roundToDouble(),
      totalPrincipal: principal.roundToDouble(),
      totalInterest: totalInterest.roundToDouble(),
    );
  }

  /// Computes month-by-month Arrear (বকেয়া বেতন) report between [fromMonth]
  /// and [toMonth] inclusive, comparing due 9th Pay Scale salary against
  /// [drawnBasicSalary] actually drawn under the prior pay scale.
  static ({
    List<
      ({
        DateTime month,
        double dueBasic,
        double drawnBasic,
        double basicDiff,
        double allowanceDiff,
        double monthArrear,
      })
    >
    rows,
    double totalBasicArrear,
    double totalAllowanceArrear,
    double totalArrear,
  })
  calculateArrearReport({
    required EmployeeProfile profile,
    required DateTime fromMonth,
    required DateTime toMonth,
    double? drawnBasicSalary,
    double? drawnMedicalAllowance,
  }) {
    final start = DateTime(fromMonth.year, fromMonth.month, 1);
    final end = DateTime(toMonth.year, toMonth.month, 1);
    if (end.isBefore(start)) {
      return (
        rows: const [],
        totalBasicArrear: 0,
        totalAllowanceArrear: 0,
        totalArrear: 0,
      );
    }

    final drawnBasic = (drawnBasicSalary != null && drawnBasicSalary > 0)
        ? drawnBasicSalary
        : ((profile.pre2026Basic != null && profile.pre2026Basic! > 0)
              ? profile.pre2026Basic!
              : profile.basicSalary);
    final drawnMed = drawnMedicalAllowance ?? profile.medicalAllowance;

    final drawnHra = BdPayScaleData.calculateHouseRent(
      basicSalary: drawnBasic,
      area: profile.postingArea,
      payGrade: profile.payGrade,
      asOf: DateTime(2026, 6, 1),
      customPercent: profile.houseRentPercent,
    ).amount;
    final drawnEdu = BdPayScaleData.educationAllowance(profile.childrenCount);
    final drawnTiffin = profile.organizationType == OrganizationType.private
        ? 0.0
        : BdPayScaleData.tiffinAllowance(profile.payGrade);
    final drawnTotalAllowances = drawnHra + drawnMed + drawnEdu + drawnTiffin;

    final rows =
        <
          ({
            DateTime month,
            double dueBasic,
            double drawnBasic,
            double basicDiff,
            double allowanceDiff,
            double monthArrear,
          })
        >[];

    var totalBasicArrear = 0.0;
    var totalAllowanceArrear = 0.0;
    var cursor = start;
    var guard = 0;

    while (!cursor.isAfter(end) && guard < 60) {
      final dueSlip = buildPayslip(
        profile: profile,
        deductions: const [],
        loans: const [],
        now: cursor,
      );
      final dueAllowances =
          dueSlip.houseRentAllowance +
          dueSlip.medicalAllowance +
          dueSlip.educationAllowance +
          dueSlip.tiffinAllowance +
          dueSlip.mobileAllowance;

      final basicDiff = (dueSlip.basicSalary - drawnBasic).clamp(
        0.0,
        double.infinity,
      );
      final allowDiff = (dueAllowances - drawnTotalAllowances).clamp(
        0.0,
        double.infinity,
      );
      final monthArrear = basicDiff + allowDiff;

      rows.add((
        month: cursor,
        dueBasic: dueSlip.basicSalary,
        drawnBasic: drawnBasic,
        basicDiff: basicDiff,
        allowanceDiff: allowDiff,
        monthArrear: monthArrear,
      ));
      totalBasicArrear += basicDiff;
      totalAllowanceArrear += allowDiff;

      cursor = DateTime(cursor.year, cursor.month + 1, 1);
      guard++;
    }

    return (
      rows: rows,
      totalBasicArrear: totalBasicArrear.roundToDouble(),
      totalAllowanceArrear: totalAllowanceArrear.roundToDouble(),
      totalArrear: (totalBasicArrear + totalAllowanceArrear).roundToDouble(),
    );
  }

  /// Calculates Bangladesh Govt Festival Bonuses (2 × 100% Basic) and
  /// Boishakhi / Bangla Noboborsho Allowance (20% of Basic).
  static ({
    double currentBasic,
    double eidBonusEach,
    double boishakhiAllowance,
    double annualBonusTotal,
    double jul2027BonusTotal,
  })
  calculateAnnualBonuses(EmployeeProfile profile, {DateTime? now}) {
    final currentBasic = effectiveBasicSalary(profile, now: now);
    final jul2027Basic = effectiveBasicSalary(
      profile,
      now: DateTime(2027, 7, 1),
    );
    final eidEach = currentBasic.roundToDouble();
    final boishakhi = (currentBasic * 0.20).roundToDouble();
    return (
      currentBasic: currentBasic,
      eidBonusEach: eidEach,
      boishakhiAllowance: boishakhi,
      annualBonusTotal: (eidEach * 2) + boishakhi,
      jul2027BonusTotal: (jul2027Basic * 2.20).roundToDouble(),
    );
  }

  /// Builds automatic career milestones (Joining, Pay Scale phases, Recreation Leave cycles, PRL & Retirement).
  static List<({DateTime date, String title, String detail})>
  buildCareerMilestones(EmployeeProfile profile, {bool isBn = true}) {
    final list = <({DateTime date, String title, String detail})>[
      (
        date: _dateOnly(profile.joiningDate),
        title: isBn ? 'চাকরিতে যোগদান' : 'Joined Service',
        detail: '${profile.designation} • ${profile.organizationName}',
      ),
    ];

    if (profile.organizationType != OrganizationType.private &&
        profile.payGrade > 0) {
      final p1 = effectiveBasicSalary(profile, now: DateTime(2026, 7, 1));
      final p2 = effectiveBasicSalary(profile, now: DateTime(2027, 1, 1));
      final p3 = effectiveBasicSalary(profile, now: DateTime(2027, 7, 1));
      final jan28 = buildPayslip(
        profile: profile,
        deductions: const [],
        loans: const [],
        now: DateTime(2028, 1, 1),
      );
      list.addAll([
        (
          date: DateTime(2026, 7, 1),
          title: isBn ? '৯ম পে-স্কেল ধাপ-১' : '9th Pay Scale Phase 1',
          detail: '${isBn ? 'মূল বেতন' : 'Basic'}: ${p1.round()}',
        ),
        (
          date: DateTime(2027, 1, 1),
          title: isBn ? '৯ম পে-স্কেল ধাপ-২' : '9th Pay Scale Phase 2',
          detail: '${isBn ? 'মূল বেতন' : 'Basic'}: ${p2.round()}',
        ),
        (
          date: DateTime(2027, 7, 1),
          title: isBn ? '১০০% স্কেল + ইনক্রিমেন্ট' : '100% Scale + Annual Inc',
          detail: '${isBn ? 'মূল বেতন' : 'Basic'}: ${p3.round()}',
        ),
        (
          date: DateTime(2028, 1, 1),
          title: isBn
              ? '২০২৮ পূর্ণাঙ্গ ভাতা কার্যকর'
              : '2028 Full Allowances Effective',
          detail: '${isBn ? 'সর্বমোট' : 'Gross'}: ${jan28.grossSalary.round()}',
        ),
      ]);
    }

    final rec = calculateRecreationLeave(profile);
    list.add((
      date: rec.nextEligibleDate,
      title: isBn
          ? 'পরবর্তী শ্রান্তি বিনোদন ছুটি'
          : 'Next Recreation Leave Eligible',
      detail: isBn ? 'প্রতি ৩ বছর অন্তর (১৫ দিন)' : '3-year cycle (15 days)',
    ));

    final ret = calculateRetirement(profile);
    list.addAll([
      (
        date: ret.prlStartDate,
        title: isBn ? 'পিআরএল (PRL) শুরু' : 'PRL Start Date',
        detail: isBn
            ? 'অবসর-পূর্ব ১ বছরের ছুটি'
            : '1-year Pre-Retirement Leave',
      ),
      (
        date: ret.finalRetirementDate,
        title: isBn ? 'চূড়ান্ত অবসর গ্রহণ' : 'Final Retirement',
        detail: isBn
            ? '${profile.retirementAge} বছর পূর্তি'
            : 'At age ${profile.retirementAge}',
      ),
    ]);

    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// Calculates official Bangladesh TA/DA (Travel & Daily Allowance) tour bill
  /// by grade tier, city corporation surcharge, halt days, mileage, and hotel stay.
  static ({
    double dailyAllowanceRate,
    double totalDailyAllowance,
    double travelAllowance,
    double hotelClaim,
    double totalClaim,
  })
  calculateTaDa({
    required int payGrade,
    required double distanceKm,
    required int haltDays,
    required bool isCityCorp,
    double mileageRatePerKm = 0,
    double hotelExpense = 0,
  }) {
    // Standard Bangladesh Govt Grade-wise Daily Allowance rates (Tk/day)
    final double baseDa = switch (payGrade) {
      <= 0 => 800.0,
      <= 5 => 1400.0,
      <= 9 => 1000.0,
      <= 16 => 750.0,
      _ => 600.0,
    };
    final effectiveDaRate = isCityCorp
        ? (baseDa * 1.25).roundToDouble()
        : baseDa;
    final totalDa = effectiveDaRate * haltDays.clamp(0, 90);

    // Default road/rail mileage if custom rate not provided
    final rateKm = mileageRatePerKm > 0
        ? mileageRatePerKm
        : (payGrade > 0 && payGrade <= 9 ? 12.0 : 8.0);
    final travelTa = (distanceKm.clamp(0, 10000) * rateKm).roundToDouble();

    final maxHotelPerNight = switch (payGrade) {
      <= 5 => 4500.0,
      <= 9 => 3000.0,
      <= 16 => 2000.0,
      _ => 1200.0,
    };
    final maxHotelTotal = maxHotelPerNight * (haltDays - 1).clamp(0, 90);
    final claimedHotel = hotelExpense <= 0
        ? 0.0
        : (hotelExpense > maxHotelTotal && maxHotelTotal > 0
              ? maxHotelTotal
              : hotelExpense);

    return (
      dailyAllowanceRate: effectiveDaRate,
      totalDailyAllowance: totalDa.roundToDouble(),
      travelAllowance: travelTa,
      hotelClaim: claimedHotel.roundToDouble(),
      totalClaim: (totalDa + travelTa + claimedHotel).roundToDouble(),
    );
  }

  /// Calculates Bangladesh NBR income tax & monthly TDS using current AY 2026-27
  /// progressive slabs (10%/15%/20%/25%/30%) and minimum tax (৳5,000/yr).
  ///
  /// For Government/Semi-Govt/Autonomous employees, House Rent, Medical,
  /// Education & Tiffin allowances are exempt; only 12× basic, 2× festival
  /// bonuses, and 20% Boishakhi allowance are taxable.
  static ({
    double annualTaxableIncome,
    double taxableExcess,
    double annualGpf,
    double grossTaxBeforeRebate,
    double gpfRebate,
    double annualTax,
    double monthlyTax,
    double effectivePercentOfBasic,
    bool minimumTaxApplied,
  })
  calculateBangladeshIncomeTax({
    required double monthlyBasic,
    required double monthlyGross,
    required OrganizationType organizationType,
    double gpfPercent = 10.0,
    double taxFreeThreshold = 375000,
    double minimumAnnualTax = 5000,
  }) {
    final double annualTaxableIncome;
    if (organizationType == OrganizationType.private) {
      final annualCash = (monthlyGross * 12) + (monthlyBasic * 2);
      final exempt = (annualCash / 3.0).clamp(0.0, 500000.0);
      annualTaxableIncome = (annualCash - exempt).clamp(0.0, double.infinity);
    } else {
      // 12 months basic + 2 festival bonuses + 20% Boishakhi allowance
      annualTaxableIncome = (monthlyBasic * 14.2).roundToDouble();
    }

    final annualGpf = (monthlyBasic * (gpfPercent / 100.0)) * 12;
    final excess = (annualTaxableIncome - taxFreeThreshold).clamp(
      0.0,
      double.infinity,
    );

    double grossTax = 0;
    var remaining = excess;
    const slabs = [
      (limit: 300000.0, rate: 0.10),
      (limit: 400000.0, rate: 0.15),
      (limit: 500000.0, rate: 0.20),
      (limit: 2000000.0, rate: 0.25),
    ];
    for (final s in slabs) {
      if (remaining <= 0) break;
      final portion = remaining < s.limit ? remaining : s.limit;
      grossTax += portion * s.rate;
      remaining -= portion;
    }
    if (remaining > 0) {
      grossTax += remaining * 0.30;
    }

    final rebateCapByIncome = annualTaxableIncome * 0.03;
    final rebateCapByInvestment = annualGpf * 0.15;
    final gpfRebate = excess <= 0
        ? 0.0
        : (rebateCapByIncome < rebateCapByInvestment
                  ? rebateCapByIncome
                  : rebateCapByInvestment)
              .clamp(0.0, 1000000.0);

    final afterRebate = (grossTax - gpfRebate).clamp(0.0, double.infinity);
    final minimumTaxApplied = excess > 0 && afterRebate < minimumAnnualTax;
    final annualTax = excess <= 0
        ? 0.0
        : (minimumTaxApplied ? minimumAnnualTax : afterRebate).roundToDouble();
    final monthlyTax = annualTax <= 0
        ? 0.0
        : (annualTax / 12.0).roundToDouble();
    final effectivePercentOfBasic = monthlyBasic > 0
        ? (monthlyTax / monthlyBasic) * 100.0
        : 0.0;

    return (
      annualTaxableIncome: annualTaxableIncome,
      taxableExcess: excess,
      annualGpf: annualGpf.roundToDouble(),
      grossTaxBeforeRebate: grossTax.roundToDouble(),
      gpfRebate: gpfRebate.roundToDouble(),
      annualTax: annualTax,
      monthlyTax: monthlyTax,
      effectivePercentOfBasic: effectivePercentOfBasic,
      minimumTaxApplied: minimumTaxApplied,
    );
  }

  /// Builds dynamic reminders from profile milestones, payslip schedule, and loans.
  static List<ReminderItem> generateAutoReminders({
    required EmployeeProfile profile,
    required List<LoanItem> loans,
    bool isBn = true,
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final items = <ReminderItem>[];

    // 1. Next monthly salary & payslip reminder
    final clampedSalaryDay = profile.salaryDayOfMonth.clamp(1, 28);
    var nextSalaryDate = DateTime(today.year, today.month, clampedSalaryDay);
    if (!nextSalaryDate.isAfter(today)) {
      nextSalaryDate = DateTime(today.year, today.month + 1, clampedSalaryDay);
    }
    items.add(
      ReminderItem(
        id: 'auto_salary',
        title: isBn
            ? 'মাসিক বেতন ও পে-স্লিপ রিমাইন্ডার'
            : 'Monthly Salary & Payslip Reminder',
        description: isBn
            ? 'প্রতি মাসের $clampedSalaryDay তারিখে বেতন ও ডিডাকশন/লোন সমন্বিত পে-স্লিপ যাচাই করুন।'
            : 'Verify salary, deductions, and loan EMIs on day $clampedSalaryDay of every month.',
        dueDate: nextSalaryDate,
        category: ReminderCategory.salary,
        isAutoGenerated: true,
      ),
    );

    // 2. Recreation leave reminder
    final rec = calculateRecreationLeave(profile, now: today);
    items.add(
      ReminderItem(
        id: 'auto_recreation',
        title: isBn
            ? 'পরবর্তী শ্রান্তি বিনোদন ছুটি (৩ বছর পর পর)'
            : 'Next Recreation Leave (3-Year Cycle)',
        description: isBn
            ? 'আবেদনের উপযোগী তারিখ (বাকি ${rec.daysRemaining} দিন)।'
            : 'Eligible in ${rec.daysRemaining} days.',
        dueDate: rec.nextEligibleDate,
        category: ReminderCategory.recreation,
        isAutoGenerated: true,
      ),
    );

    // 3. Increment reminder
    final inc = calculateNextIncrement(profile, now: today);
    items.add(
      ReminderItem(
        id: 'auto_increment',
        title: isBn ? 'বার্ষিক বেতন ইনক্রিমেন্ট' : 'Annual Salary Increment',
        description: isBn
            ? 'সম্ভাব্য নতুন মূল বেতন ৳${inc.nextBasic.toStringAsFixed(0)} (+৳${inc.incrementAmount.toStringAsFixed(0)})'
            : 'Projected Basic ৳${inc.nextBasic.toStringAsFixed(0)} (+৳${inc.incrementAmount.toStringAsFixed(0)})',
        dueDate: inc.nextIncrementDate,
        category: ReminderCategory.increment,
        isAutoGenerated: true,
      ),
    );

    // 4. PRL / Retirement reminder
    final ret = calculateRetirement(profile, now: today);
    items.add(
      ReminderItem(
        id: 'auto_retirement',
        title: ret.isInPrl
            ? (isBn
                  ? 'অবসর (Retirement) চূড়ান্ত তারিখ'
                  : 'Final Retirement Date')
            : (isBn ? 'পিআরএল (PRL) শুরুর তারিখ' : 'PRL Start Date'),
        description: isBn
            ? 'বয়স ${profile.retirementAge} বছর অনুযায়ী অবসর প্রস্তুতি।'
            : 'Based on ${profile.retirementAge}-year retirement policy.',
        dueDate: ret.isInPrl ? ret.finalRetirementDate : ret.prlStartDate,
        category: ReminderCategory.retirement,
        isAutoGenerated: true,
      ),
    );

    // 5. Active loan payoff reminder
    for (final loan in loans.where((l) => l.isActive && !l.isCompleted)) {
      final payoffDate = DateTime(
        today.year,
        today.month + loan.remainingInstallments,
        clampedSalaryDay,
      );
      items.add(
        ReminderItem(
          id: 'auto_loan_${loan.id}',
          title: isBn
              ? '${loan.title} — শেষ কিস্তি'
              : '${loan.title} — Final EMI',
          description: isBn
              ? 'মাসিক ৳${loan.monthlyInstallment.toStringAsFixed(0)} করে আর ${loan.remainingInstallments}টি কিস্তি বাকি।'
              : '${loan.remainingInstallments} EMIs left at ৳${loan.monthlyInstallment.toStringAsFixed(0)}/month.',
          dueDate: payoffDate,
          category: ReminderCategory.loan,
          isAutoGenerated: true,
        ),
      );
    }

    items.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return items;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
