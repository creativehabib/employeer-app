import 'dart:math' as math;
import '../../domain/models/employee_profile.dart';
import '../../domain/models/pay_scale_grade.dart';

enum PostingArea {
  dhakaCity('Dhaka City Corp.', 'ঢাকা সিটি কর্পোরেশন'),
  otherCity('Other City Corp. / Major City', 'অন্যান্য সিটি / জেলা শহর'),
  otherArea('Other Area / Upazila', 'অন্যান্য এলাকা / উপজেলা'),
  custom('Custom %', 'কাস্টম %');

  const PostingArea(this.labelEn, this.labelBn);
  final String labelEn;
  final String labelBn;
  String label(bool isBn) => isBn ? labelBn : labelEn;
}

/// Bangladesh National Pay Scale 2015 (Grades 1 to 20) plus official allowances.
class BdPayScaleData {
  static const List<PayScaleGrade> grades = [
    PayScaleGrade(
      grade: 1,
      titleBn: 'গ্রেড-১ (নির্ধারিত)',
      startBasic: 78000,
      maxBasic: 78000,
      incrementRate: 0,
      totalStages: 1,
    ),
    PayScaleGrade(
      grade: 2,
      titleBn: 'গ্রেড-২',
      startBasic: 66000,
      maxBasic: 76490,
      incrementRate: 0.0375,
      totalStages: 5,
    ),
    PayScaleGrade(
      grade: 3,
      titleBn: 'গ্রেড-৩',
      startBasic: 56500,
      maxBasic: 74400,
      incrementRate: 0.04,
      totalStages: 8,
    ),
    PayScaleGrade(
      grade: 4,
      titleBn: 'গ্রেড-৪',
      startBasic: 50000,
      maxBasic: 71200,
      incrementRate: 0.04,
      totalStages: 10,
    ),
    PayScaleGrade(
      grade: 5,
      titleBn: 'গ্রেড-৫',
      startBasic: 43000,
      maxBasic: 69850,
      incrementRate: 0.04,
      totalStages: 14,
    ),
    PayScaleGrade(
      grade: 6,
      titleBn: 'গ্রেড-৬',
      startBasic: 35500,
      maxBasic: 67010,
      incrementRate: 0.045,
      totalStages: 16,
    ),
    PayScaleGrade(
      grade: 7,
      titleBn: 'গ্রেড-৭',
      startBasic: 29000,
      maxBasic: 63410,
      incrementRate: 0.045,
      totalStages: 19,
    ),
    PayScaleGrade(
      grade: 8,
      titleBn: 'গ্রেড-৮',
      startBasic: 23000,
      maxBasic: 55470,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 9,
      titleBn: 'গ্রেড-৯',
      startBasic: 22000,
      maxBasic: 53060,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 10,
      titleBn: 'গ্রেড-১০',
      startBasic: 16000,
      maxBasic: 38640,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 11,
      titleBn: 'গ্রেড-১১',
      startBasic: 12500,
      maxBasic: 30230,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 12,
      titleBn: 'গ্রেড-১২',
      startBasic: 11300,
      maxBasic: 27300,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 13,
      titleBn: 'গ্রেড-১৩',
      startBasic: 11000,
      maxBasic: 26590,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 14,
      titleBn: 'গ্রেড-১৪',
      startBasic: 10200,
      maxBasic: 24680,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 15,
      titleBn: 'গ্রেড-১৫',
      startBasic: 9700,
      maxBasic: 23490,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 16,
      titleBn: 'গ্রেড-১৬',
      startBasic: 9300,
      maxBasic: 22490,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 17,
      titleBn: 'গ্রেড-১৭',
      startBasic: 9000,
      maxBasic: 21800,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 18,
      titleBn: 'গ্রেড-১৮',
      startBasic: 8800,
      maxBasic: 21310,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 19,
      titleBn: 'গ্রেড-১৯',
      startBasic: 8500,
      maxBasic: 20570,
      incrementRate: 0.05,
      totalStages: 20,
    ),
    PayScaleGrade(
      grade: 20,
      titleBn: 'গ্রেড-২০',
      startBasic: 8250,
      maxBasic: 20010,
      incrementRate: 0.05,
      totalStages: 20,
    ),
  ];

  static PayScaleGrade gradeByNumber(
    int grade, {
    double customBasic = 20000,
    double customRate = 5.0,
  }) {
    if (grade == 0) {
      return PayScaleGrade(
        grade: 0,
        titleBn: 'কাস্টম / বেসরকারি স্কেল',
        startBasic: customBasic,
        maxBasic: customBasic * 3,
        incrementRate: customRate / 100.0,
        totalStages: 20,
      );
    }
    return grades.firstWhere(
      (g) => g.grade == grade,
      orElse: () => grades[8], // Grade 9 fallback
    );
  }

  /// Calculates official Bangladesh National Pay Scale 2015 house rent rate & amount.
  static ({double percent, double amount}) calculateHouseRent({
    required double basicSalary,
    required PostingArea area,
    int? payGrade,
    DateTime? asOf,
    double customPercent = 45.0,
  }) {
    if (area == PostingArea.custom) {
      return (
        percent: customPercent,
        amount: (basicSalary * customPercent / 100.0).roundToDouble(),
      );
    }

    // From Jan 1, 2028: 9th Pay Scale (2026) grade-based HRA percentages apply.
    if (asOf != null &&
        !asOf.isBefore(DateTime(2028, 1, 1)) &&
        payGrade != null &&
        payGrade > 0) {
      final double pct = switch (payGrade) {
        >= 16 => switch (area) {
          PostingArea.dhakaCity => 60.0,
          PostingArea.otherCity => 50.0,
          PostingArea.otherArea => 40.0,
          PostingArea.custom => customPercent,
        },
        >= 10 => switch (area) {
          PostingArea.dhakaCity => 50.0,
          PostingArea.otherCity => 40.0,
          PostingArea.otherArea => 35.0,
          PostingArea.custom => customPercent,
        },
        >= 5 => switch (area) {
          PostingArea.dhakaCity => 45.0,
          PostingArea.otherCity => 35.0,
          PostingArea.otherArea => 30.0,
          PostingArea.custom => customPercent,
        },
        _ => switch (area) {
          PostingArea.dhakaCity => 40.0,
          PostingArea.otherCity => 30.0,
          PostingArea.otherArea => 25.0,
          PostingArea.custom => customPercent,
        },
      };
      return (
        percent: pct,
        amount: (basicSalary * pct / 100.0).roundToDouble(),
      );
    }

    final (double pct, double minFloor) = switch (area) {
      PostingArea.dhakaCity => switch (basicSalary) {
        <= 9700 => (65.0, 5600.0),
        <= 16000 => (60.0, 6400.0),
        <= 35500 => (55.0, 9600.0),
        _ => (50.0, 19500.0),
      },
      PostingArea.otherCity => switch (basicSalary) {
        <= 9700 => (55.0, 5000.0),
        <= 16000 => (50.0, 5400.0),
        <= 35500 => (45.0, 8000.0),
        _ => (40.0, 16000.0),
      },
      PostingArea.otherArea => switch (basicSalary) {
        <= 9700 => (50.0, 4500.0),
        <= 16000 => (45.0, 4800.0),
        <= 35500 => (40.0, 7000.0),
        _ => (35.0, 13800.0),
      },
      PostingArea.custom => (customPercent, 0.0),
    };

    final computed = (basicSalary * pct / 100.0).roundToDouble();
    return (percent: pct, amount: computed < minFloor ? minFloor : computed);
  }

  /// Education allowance: 0 children -> 0, 1 child -> 500, 2+ children -> 1000.
  static double educationAllowance(int childrenCount) {
    if (childrenCount <= 0) return 0;
    if (childrenCount == 1) return 500;
    return 1000;
  }

  /// Tiffin allowance: Tk 200/month for Grades 11-20.
  static double tiffinAllowance(int payGrade) {
    if (payGrade >= 11 && payGrade <= 20) return 200;
    return 0;
  }

  /// 2025-2026 Special Benefit / Incentive Allowance for govt & autonomous staff:
  /// Grades 1-9: 10% of basic (min Tk 1,500)
  /// Grades 10-20: 15% of basic (min Tk 1,500)
  static double specialBenefitAllowance({
    required double basicSalary,
    required int payGrade,
    required OrganizationType organizationType,
  }) {
    if (organizationType == OrganizationType.private || payGrade <= 0) {
      return 0;
    }
    final rate = payGrade <= 9 ? 0.10 : 0.15;
    final computed = (basicSalary * rate).roundToDouble();
    return computed < 1500.0 ? 1500.0 : computed;
  }

  /// 2026–2028 Medical Allowance (Section 13 of 9th Pay Scale increases it to Tk 3,000/month
  /// from Jan 1, 2028).
  static double medicalAllowanceFor({
    required double configuredAmount,
    required int payGrade,
    required OrganizationType organizationType,
    required DateTime asOf,
  }) {
    if (organizationType == OrganizationType.private || payGrade <= 0) {
      return configuredAmount;
    }
    final d = DateTime(asOf.year, asOf.month, asOf.day);
    if (!d.isBefore(DateTime(2028, 1, 1))) {
      return configuredAmount < 3000.0 ? 3000.0 : configuredAmount;
    }
    return configuredAmount;
  }

  /// Mobile allowance introduced in 2028 full scale (Tk 150/month for govt/autonomous staff).
  static double mobileAllowanceFor({
    required int payGrade,
    required OrganizationType organizationType,
    required DateTime asOf,
  }) {
    if (organizationType == OrganizationType.private || payGrade <= 0) {
      return 0.0;
    }
    final d = DateTime(asOf.year, asOf.month, asOf.day);
    return d.isBefore(DateTime(2028, 1, 1)) ? 0.0 : 150.0;
  }

  /// 9th National Pay Scale (2026) starting and top basic by grade (1-20).
  static const Map<int, ({double start, double max})> payScale2026 = {
    1: (start: 156000, max: 156000),
    2: (start: 132000, max: 153000),
    3: (start: 113000, max: 148800),
    4: (start: 100000, max: 142400),
    5: (start: 86000, max: 139700),
    6: (start: 71000, max: 134000),
    7: (start: 58000, max: 126800),
    8: (start: 46000, max: 110800),
    9: (start: 44000, max: 105900),
    10: (start: 32000, max: 77300),
    11: (start: 25000, max: 60500),
    12: (start: 24300, max: 58700),
    13: (start: 24000, max: 58000),
    14: (start: 23500, max: 56800),
    15: (start: 22800, max: 55200),
    16: (start: 21900, max: 52900),
    17: (start: 21400, max: 51900),
    18: (start: 21000, max: 50800),
    19: (start: 20500, max: 49600),
    20: (start: 20000, max: 48400),
  };

  /// Generates all 9th Pay Scale (2026) progression stages for [payGrade]
  /// (rounded up in 100-Taka steps matching official Grade tables, e.g. Grade 10:
  /// 32,000 - 33,600 - 35,300 - 37,100 - 38,900 - 40,900 ...).
  static List<double> stages2026(int payGrade) {
    final target = payScale2026[payGrade];
    final oldGrade = gradeByNumber(payGrade);
    if (target == null) return oldGrade.stages;
    if (payGrade == 1 ||
        oldGrade.incrementRate <= 0 ||
        oldGrade.totalStages <= 1) {
      return [target.start];
    }
    final list = <double>[];
    for (var i = 0; i < oldGrade.totalStages; i++) {
      final raw = target.start * math.pow(1 + oldGrade.incrementRate, i);
      final rounded = (raw / 100.0).ceil() * 100.0;
      list.add(rounded > target.max ? target.max : rounded);
    }
    return list;
  }

  /// Returns the 9th Pay Scale (2026) basic at a 1-based [stage1Based] step.
  static double target2026StageBasic({
    required int payGrade,
    required int stage1Based,
  }) {
    final stageList = stages2026(payGrade);
    final idx = (stage1Based - 1).clamp(0, stageList.length - 1);
    return stageList[idx];
  }

  /// Finds the closest 1-based stage index in the 9th Pay Scale (2026) for [basic].
  static int stageIndex2026For(int payGrade, double basic) {
    final stageList = stages2026(payGrade);
    var bestIndex = 0;
    var bestDiff = (stageList.first - basic).abs();
    for (var i = 1; i < stageList.length; i++) {
      final diff = (stageList[i] - basic).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIndex = i;
      }
    }
    return bestIndex + 1;
  }

  /// Computes the target 9th Pay Scale (2026) basic corresponding to a 2015 basic.
  static double target2026Basic({
    required int payGrade,
    required double base2015Basic,
  }) {
    final target = payScale2026[payGrade];
    if (target == null) return base2015Basic;
    final oldGrade = gradeByNumber(payGrade);
    if (oldGrade.startBasic <= 0) return target.start;
    final ratio = base2015Basic / oldGrade.startBasic;
    final scaled = ((target.start * ratio) / 10).round() * 10.0;
    return scaled.clamp(target.start, target.max);
  }

  /// Official 2026 National Pay Scale iBAS++ step-by-step fixation breakdown
  /// (items 1–16 of "চলমান বেতন নির্ধারণ ও ভাতাদি-২০২৬ (iBAS++ Format)") for
  /// any grade (1–20) given the employee's 2015-scale basic on 30-06-2026.
  static ({
    double basicOn30Jun2026,
    double oldGradeStart,
    double difference,
    double newGradeStart,
    double combined,
    double newScaleMatchingStep,
    double newScaleAfterJul2026Inc,
    double jul2026IncrementAmount,
    double totalHikeGap,
    double phase1Add,
    double phase1Jul2026Payable,
    double phase2Add,
    double phase2Jan2027Payable,
    double phase3Add,
    double phase3Jul2027Base,
    double jul2027WithIncrement,
    int phase3Stage1Based,
  })
  calculateIbasFixation({
    required int payGrade,
    required double basicOn30Jun2026,
  }) {
    final oldGrade = gradeByNumber(payGrade);
    final oldStart = oldGrade.startBasic;
    final newStart = payScale2026[payGrade]?.start ?? oldStart;
    final diff = (basicOn30Jun2026 - oldStart).clamp(0.0, double.infinity);
    final combined = newStart + diff;

    final stageList = stages2026(payGrade);
    var step6Idx = stageList.indexWhere((s) => s >= combined);
    if (step6Idx < 0) step6Idx = stageList.length - 1;
    final step6 = stageList[step6Idx];

    final step7Idx = (step6Idx + 1) < stageList.length
        ? step6Idx + 1
        : step6Idx;
    final step7 = stageList[step7Idx];
    final jul2026Inc = (step7 - step6).clamp(0.0, double.infinity);

    final hikeGap = (step6 - basicOn30Jun2026).clamp(0.0, double.infinity);
    final isLowerTier = payGrade >= 10;
    final p1 = isLowerTier ? 0.50 : 0.40;
    final p2 = isLowerTier ? 0.75 : 0.70;

    final phase1Add = (hikeGap * p1).roundToDouble();
    final phase1Jul2026 = basicOn30Jun2026 + phase1Add + jul2026Inc;
    final phase2Add = (hikeGap * (p2 - p1)).roundToDouble();
    final phase2Jan2027 = phase1Jul2026 + phase2Add;
    final phase3Add = (hikeGap - phase1Add - phase2Add).clamp(
      0.0,
      double.infinity,
    );
    final phase3Jul2027Base = phase2Jan2027 + phase3Add;

    final jul2027IncIdx = (step7Idx + 1) < stageList.length
        ? step7Idx + 1
        : step7Idx;
    final jul2027WithInc = stageList[jul2027IncIdx];

    return (
      basicOn30Jun2026: basicOn30Jun2026,
      oldGradeStart: oldStart,
      difference: diff,
      newGradeStart: newStart,
      combined: combined,
      newScaleMatchingStep: step6,
      newScaleAfterJul2026Inc: step7,
      jul2026IncrementAmount: jul2026Inc,
      totalHikeGap: hikeGap,
      phase1Add: phase1Add,
      phase1Jul2026Payable: phase1Jul2026,
      phase2Add: phase2Add,
      phase2Jan2027Payable: phase2Jan2027,
      phase3Add: phase3Add,
      phase3Jul2027Base: phase3Jul2027Base,
      jul2027WithIncrement: jul2027WithInc,
      phase3Stage1Based: step7Idx + 1,
    );
  }

  /// Returns the 9th Pay Scale (2026) phase multiplier relative to 2015 scale
  /// for a given [payGrade] and date [asOf].
  static ({double multiplier, int phaseNumber}) phased2026Multiplier({
    required int payGrade,
    required OrganizationType organizationType,
    required DateTime asOf,
  }) {
    if (organizationType == OrganizationType.private || payGrade <= 0) {
      return (multiplier: 1.0, phaseNumber: 3);
    }

    final target = payScale2026[payGrade];
    final oldGrade = gradeByNumber(payGrade);
    final fullRatio = (target != null && oldGrade.startBasic > 0)
        ? target.start / oldGrade.startBasic
        : 1.0;
    final hikeRatio = (fullRatio - 1.0).clamp(0.0, double.infinity);

    final d = DateTime(asOf.year, asOf.month, asOf.day);
    final isLowerTier = payGrade >= 10;

    if (d.isBefore(DateTime(2026, 7, 1))) {
      return (multiplier: 1.0, phaseNumber: 0);
    } else if (d.isBefore(DateTime(2027, 1, 1))) {
      final factor = isLowerTier ? 0.50 : 0.40;
      return (multiplier: 1.0 + hikeRatio * factor, phaseNumber: 1);
    } else if (d.isBefore(DateTime(2027, 7, 1))) {
      final factor = isLowerTier ? 0.75 : 0.70;
      return (multiplier: 1.0 + hikeRatio * factor, phaseNumber: 2);
    } else {
      return (multiplier: 1.0 + hikeRatio, phaseNumber: 3);
    }
  }

  /// Calculates phased basic salary from [anchorDate] (when [enteredBasic] was
  /// set) to [asOf], avoiding double-applying Phase 1 if the user registered
  /// during/after Phase 1 with their current office basic.
  static ({
    double effectiveBasic,
    double fullTargetBasic,
    double phaseFactor,
    int phaseNumber,
    bool allowancesAtPreviousScale,
  })
  phased2026Breakdown({
    required double base2015Basic,
    required int payGrade,
    required OrganizationType organizationType,
    required DateTime asOf,
    DateTime? anchorDate,
    double? pre2026Basic,
  }) {
    if (organizationType == OrganizationType.private || payGrade <= 0) {
      return (
        effectiveBasic: base2015Basic,
        fullTargetBasic: base2015Basic,
        phaseFactor: 1.0,
        phaseNumber: 3,
        allowancesAtPreviousScale: false,
      );
    }

    final d = DateTime(asOf.year, asOf.month, asOf.day);
    final anchor = anchorDate != null
        ? DateTime(anchorDate.year, anchorDate.month, anchorDate.day)
        : DateTime(2026, 6, 30);

    final targetPhase = phased2026Multiplier(
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: asOf,
    );

    // When pre-2026 (2015 scale, as of 30-06-2026) basic is provided, compute
    // the official 2026 iBAS++ phased fixation across all 20 grades.
    if (pre2026Basic != null &&
        pre2026Basic > 0 &&
        !d.isBefore(DateTime(2026, 7, 1))) {
      final ibas = calculateIbasFixation(
        payGrade: payGrade,
        basicOn30Jun2026: pre2026Basic,
      );
      final double effective;
      if (d.isBefore(DateTime(2027, 1, 1))) {
        effective = ibas.phase1Jul2026Payable;
      } else if (d.isBefore(DateTime(2027, 7, 1))) {
        effective = ibas.phase2Jan2027Payable;
      } else {
        effective = ibas.phase3Jul2027Base;
      }
      return (
        effectiveBasic: effective,
        fullTargetBasic: ibas.phase3Jul2027Base,
        phaseFactor: targetPhase.multiplier,
        phaseNumber: targetPhase.phaseNumber,
        allowancesAtPreviousScale: d.isBefore(DateTime(2028, 1, 1)),
      );
    }

    final anchorPhase = phased2026Multiplier(
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: anchor,
    );
    final fullPhase = phased2026Multiplier(
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: DateTime(2027, 7, 1),
    );

    final ratio = anchorPhase.multiplier > 0
        ? targetPhase.multiplier / anchorPhase.multiplier
        : 1.0;
    final effective = ratio == 1.0
        ? base2015Basic
        : ((base2015Basic * ratio) / 10).round() * 10.0;

    final fullRatio = anchorPhase.multiplier > 0
        ? fullPhase.multiplier / anchorPhase.multiplier
        : 1.0;
    final fullTarget = ((base2015Basic * fullRatio) / 10).round() * 10.0;

    return (
      effectiveBasic: effective,
      fullTargetBasic: fullTarget,
      phaseFactor: targetPhase.multiplier,
      phaseNumber: targetPhase.phaseNumber,
      allowancesAtPreviousScale: d.isBefore(DateTime(2028, 1, 1)),
    );
  }

  /// Official Bangladesh Public & Executive Order Holidays (2026–2027)
  /// with categories (`General`, `Executive`, `Religious`).
  static final List<
    ({DateTime date, String titleEn, String titleBn, String category})
  >
  govtHolidays = [
    (
      date: DateTime(2026, 2, 21),
      titleEn: 'Shaheed Day & Int\'l Mother Language Day',
      titleBn: 'শহীদ দিবস ও আন্তর্জাতিক মাতৃভাষা দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2026, 3, 21),
      titleEn: 'Eid-ul-Fitr Holiday',
      titleBn: 'ঈদুল ফিতর (চাঁদ দেখা সাপেক্ষে)',
      category: 'Executive',
    ),
    (
      date: DateTime(2026, 3, 26),
      titleEn: 'Independence & National Day',
      titleBn: 'স্বাধীনতা ও জাতীয় দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2026, 4, 14),
      titleEn: 'Bengali New Year (Pohela Boishakh)',
      titleBn: 'বাংলা নববর্ষ (পহেলা বৈশাখ)',
      category: 'General',
    ),
    (
      date: DateTime(2026, 5, 1),
      titleEn: 'May Day (Labour Day)',
      titleBn: 'মহান মে দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2026, 5, 28),
      titleEn: 'Eid-ul-Adha Holiday',
      titleBn: 'ঈদুল আজহা (চাঁদ দেখা সাপেক্ষে)',
      category: 'Executive',
    ),
    (
      date: DateTime(2026, 8, 5),
      titleEn: 'July Mass Uprising Day',
      titleBn: 'জুলাই গণঅভ্যুত্থান দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2026, 10, 21),
      titleEn: 'Durga Puja (Dashami)',
      titleBn: 'দুর্গাপূজা (বিজয়া দশমী)',
      category: 'General',
    ),
    (
      date: DateTime(2026, 12, 16),
      titleEn: 'Victory Day',
      titleBn: 'মহান বিজয় দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2026, 12, 25),
      titleEn: 'Christmas Day',
      titleBn: 'বড়দিন (যিশু খ্রিস্টের জন্মদিন)',
      category: 'General',
    ),
    (
      date: DateTime(2027, 2, 21),
      titleEn: 'Shaheed Day & Int\'l Mother Language Day',
      titleBn: 'শহীদ দিবস ও আন্তর্জাতিক মাতৃভাষা দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2027, 3, 10),
      titleEn: 'Eid-ul-Fitr Holiday',
      titleBn: 'ঈদুল ফিতর (চাঁদ দেখা সাপেক্ষে)',
      category: 'Executive',
    ),
    (
      date: DateTime(2027, 3, 26),
      titleEn: 'Independence & National Day',
      titleBn: 'স্বাধীনতা ও জাতীয় দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2027, 4, 14),
      titleEn: 'Bengali New Year (Pohela Boishakh)',
      titleBn: 'বাংলা নববর্ষ (পহেলা বৈশাখ)',
      category: 'General',
    ),
    (
      date: DateTime(2027, 5, 1),
      titleEn: 'May Day (Labour Day)',
      titleBn: 'মহান মে দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2027, 5, 17),
      titleEn: 'Eid-ul-Adha Holiday',
      titleBn: 'ঈদুল আজহা (চাঁদ দেখা সাপেক্ষে)',
      category: 'Executive',
    ),
    (
      date: DateTime(2027, 8, 5),
      titleEn: 'July Mass Uprising Day',
      titleBn: 'জুলাই গণঅভ্যুত্থান দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2027, 12, 16),
      titleEn: 'Victory Day',
      titleBn: 'মহান বিজয় দিবস',
      category: 'General',
    ),
    (
      date: DateTime(2027, 12, 25),
      titleEn: 'Christmas Day',
      titleBn: 'বড়দিন',
      category: 'General',
    ),
  ];
}
