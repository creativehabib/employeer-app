import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/deduction_item.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/models/loan_item.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleProfile = EmployeeProfile(
    id: 'u1',
    fullName: 'রাশেদুল ইসলাম',
    email: 'rashed@example.com',
    designation: 'সহকারী প্রোগ্রামার',
    organizationName: 'আইসিটি অধিদপ্তর',
    organizationType: OrganizationType.government,
    dateOfBirth: DateTime(1990, 6, 15),
    joiningDate: DateTime(2019, 1, 10),
    retirementAge: 59,
    payGrade: 9,
    basicSalary: 22000,
    houseRentPercent: 45,
    medicalAllowance: 1500,
    otherAllowance: 500,
    casualLeaveLimit: 20,
    earnedLeaveBalanceDays: 90,
    createdAt: DateTime(2026, 6, 1),
  );

  group('ServiceCalculator', () {
    test('calculates 3-year recreation leave from joining date', () {
      final status = ServiceCalculator.calculateRecreationLeave(
        sampleProfile,
        now: DateTime(2026, 2, 1),
      );
      // 2019 -> 2022 -> 2025 -> 2028
      expect(status.completedCycles, 2);
      expect(status.nextEligibleDate, DateTime(2028, 1, 10));
    });

    test('uses lastRecreationLeaveDate when provided', () {
      final updated = sampleProfile.copyWith(
        lastRecreationLeaveDate: DateTime(2024, 5, 1),
      );
      final status = ServiceCalculator.calculateRecreationLeave(
        updated,
        now: DateTime(2026, 2, 1),
      );
      expect(status.completedCycles, 0);
      expect(status.nextEligibleDate, DateTime(2027, 5, 1));
    });

    test('calculates PRL and final retirement date accurately', () {
      final timeline = ServiceCalculator.calculateRetirement(
        sampleProfile,
        now: DateTime(2026, 1, 1),
      );
      // Born 1990-06-15 + 59 years = 2049-06-15 -> day before = 2049-06-14
      expect(timeline.finalRetirementDate, DateTime(2049, 6, 14));
      expect(timeline.prlStartDate, DateTime(2048, 6, 14));
      expect(timeline.isRetired, isFalse);
      expect(timeline.isInPrl, isFalse);
    });

    test('calculates 9th Pay Scale 2026-2028 phased increments accurately', () {
      // Grade 9 (22,000 baseline + Jul 1 2026 annual increment = 23,100; Phase 1 = 1.4x = 32,340):
      final dec2026 = ServiceCalculator.calculateNextIncrement(
        sampleProfile,
        now: DateTime(2026, 12, 17),
      );
      expect(dec2026.currentBasic, 32340);
      expect(dec2026.nextBasic, 39270);
      expect(dec2026.nextIncrementDate, DateTime(2027, 1, 1));

      // Phase 3 (Jul 1, 2027): 100% of 9th Pay Scale + 2026 & 2027 annual increments
      final jul2027 = ServiceCalculator.effectiveBasicSalary(
        sampleProfile,
        now: DateTime(2027, 7, 1),
      );
      expect(jul2027, greaterThan(44000));
    });

    test('builds monthly payslip with deductions, loans, and July increment', () {
      final deductions = [
        const DeductionItem(
          id: 'd1',
          title: 'GPF',
          value: 10,
          valueType: DeductionValueType.percentOfBasic,
        ),
        const DeductionItem(
          id: 'd2',
          title: 'কল্যাণ তহবিল',
          value: 150,
          valueType: DeductionValueType.fixed,
        ),
      ];
      final loans = [
        const LoanItem(
          id: 'l1',
          title: 'কম্পিউটার লোন',
          totalAmount: 50000,
          monthlyInstallment: 2500,
          totalInstallments: 20,
          paidInstallments: 5,
        ),
      ];

      final decSlip = ServiceCalculator.buildPayslip(
        profile: sampleProfile,
        deductions: deductions,
        loans: loans,
        forNextMonth: false,
        now: DateTime(2026, 12, 17),
      );
      // Dec 2026 Phase 1 basic = 32,340 (1.4x of 23,100)
      // HRA before 2028 uses pre-2026 baseline 23,100 * 55% = 12,710 (rounded 12,705 -> 23100 * 0.55 = 12705)
      expect(decSlip.basicSalary, 32340);
      expect(decSlip.houseRentAllowance, 12705);
      expect(decSlip.grossSalary, 47045);

      // Next Month (Jan 2027 Phase 2): 1.7x of 23,100 = 39,270
      final jan2027Projection = ServiceCalculator.buildPayslip(
        profile: sampleProfile,
        deductions: deductions,
        loans: loans,
        forNextMonth: true,
        now: DateTime(2026, 12, 17),
      );
      expect(jan2027Projection.basicSalary, 39270);
      expect(jan2027Projection.houseRentAllowance, 12705);
      expect(jan2027Projection.isNextMonthProjection, isTrue);

      // Test user registering today (Dec 17, 2026) with current office basic 30,080
      // and previous 2015 basic 19,460 (Stage 5 -> 9th Scale Stage 5 = 38,900,
      // Jan 2027 Phase 2 = 34,490, Jul 2027 + annual inc Stage 6 = 40,900):
      final currentUser = sampleProfile.copyWith(
        payGrade: 10,
        basicSalary: 30080,
        pre2026Basic: 19460,
        postingArea: PostingArea.dhakaCity,
        createdAt: DateTime(2026, 12, 17),
      );
      final currentSlip = ServiceCalculator.buildPayslip(
        profile: currentUser,
        deductions: const [],
        loans: const [],
        now: DateTime(2026, 12, 17),
      );
      expect(currentSlip.basicSalary, 30080);
      expect(currentSlip.houseRentAllowance, 10703);

      // Next Month (Jan 2027, +25% Phase 2) must be exact 34,490 (midpoint 30,080..38,900)
      final jan2027Grade10Inc = ServiceCalculator.calculateNextIncrement(
        currentUser,
        now: DateTime(2026, 12, 17),
      );
      expect(jan2027Grade10Inc.nextBasic, 34490);
      expect(jan2027Grade10Inc.phase3Base2027, 38900);
      expect(jan2027Grade10Inc.july2027WithIncrement, 40900);

      // Jul 1, 2027 (+25% Phase 3 + July annual increment) must be 40,900
      final jul2027Grade10 = ServiceCalculator.effectiveBasicSalary(
        currentUser,
        now: DateTime(2027, 7, 1),
      );
      expect(jul2027Grade10, 40900);

      // Official iBAS++ Grade 10 breakdown check (pre-2026: 19,460 -> 30,080 -> 34,490 -> 38,900 -> 40,900)
      final ibas = BdPayScaleData.calculateIbasFixation(
        payGrade: 10,
        basicOn30Jun2026: 19460,
      );
      expect(ibas.difference, 3460);
      expect(ibas.combined, 35460);
      expect(ibas.newScaleMatchingStep, 37100);
      expect(ibas.newScaleAfterJul2026Inc, 38900);
      expect(ibas.totalHikeGap, 17640);
      expect(ibas.phase1Jul2026Payable, 30080);
      expect(ibas.phase2Jan2027Payable, 34490);
      expect(ibas.phase3Jul2027Base, 38900);
      expect(ibas.jul2027WithIncrement, 40900);

      // From Jan 1, 2028, HRA (50% = 20,450), Medical (3,000), Mobile (150), Education (500) -> Gross 65,000
      final slip2028 = ServiceCalculator.buildPayslip(
        profile: currentUser.copyWith(childrenCount: 1, otherAllowance: 0),
        deductions: const [],
        loans: const [],
        now: DateTime(2028, 1, 5),
      );
      expect(slip2028.basicSalary, 40900);
      expect(slip2028.houseRentPercent, 50.0);
      expect(slip2028.houseRentAllowance, 20450);
      expect(slip2028.medicalAllowance, 3000);
      expect(slip2028.mobileAllowance, 150);
      expect(slip2028.educationAllowance, 500);
      expect(slip2028.tiffinAllowance, 0);
      expect(slip2028.grossSalary, 65000);

      // Jan 2028: Full 9th Pay Scale HRA applies on full basic (Grade 9 Dhaka = 45% of 44,000 = 19,800)
      final jan2028Slip = ServiceCalculator.buildPayslip(
        profile: sampleProfile,
        deductions: deductions,
        loans: loans,
        forNextMonth: false,
        now: DateTime(2028, 1, 5),
      );
      expect(jan2028Slip.houseRentPercent, 45.0);
      expect(jan2028Slip.houseRentAllowance, greaterThan(12100));
    });

    test(
      'computes Grade 10 Dhaka City HRA accurately for 2026 (60%) and 2028 (50%)',
      () {
        final grade10Dhaka = sampleProfile.copyWith(
          payGrade: 10,
          basicSalary: 16000,
          pre2026Basic: 16000,
          postingArea: PostingArea.dhakaCity,
          childrenCount: 1,
          otherAllowance: 0,
        );
        final dec2026Slip = ServiceCalculator.buildPayslip(
          profile: grade10Dhaka,
          deductions: const [],
          loans: const [],
          now: DateTime(2026, 12, 17),
        );
        // 2015 Grade 10 (16,000) Dhaka = 60% (9,600)
        expect(dec2026Slip.houseRentPercent, 60.0);
        expect(dec2026Slip.houseRentAllowance, 9600);
        expect(dec2026Slip.educationAllowance, 500);

        final jan2028Slip = ServiceCalculator.buildPayslip(
          profile: grade10Dhaka,
          deductions: const [],
          loans: const [],
          now: DateTime(2028, 1, 5),
        );
        // 9th Pay Scale (2028) Grade 10 Dhaka = 50%
        expect(jan2028Slip.houseRentPercent, 50.0);
      },
    );

    test(
      'computes Grade 10 transition payslip with pre-2026 basic and decimal deductions',
      () {
        final userProfile = sampleProfile.copyWith(
          payGrade: 10,
          basicSalary: 30080,
          pre2026Basic: 19460,
          postingArea: PostingArea.dhakaCity,
          childrenCount: 1,
          medicalAllowance: 1500,
          otherAllowance: 0,
          autoIncomeTax: false,
          createdAt: DateTime(2026, 12, 1),
        );
        final deductions = [
          DeductionItem(
            id: 'd1',
            title: 'Office Deductions',
            value: 22533.80,
            valueType: DeductionValueType.fixed,
            isActive: true,
          ),
        ];
        final slip = ServiceCalculator.buildPayslip(
          profile: userProfile,
          deductions: deductions,
          loans: const [],
          now: DateTime(2026, 12, 17),
        );
        expect(slip.basicSalary, 30080);
        expect(slip.houseRentPercent, 55.0);
        expect(slip.houseRentAllowance, 10703);
        expect(slip.medicalAllowance, 1500);
        expect(slip.educationAllowance, 500);
        expect(slip.grossSalary, 42783);
        expect(slip.totalDeductions, 22533.8);
        expect(slip.netSalary.round(), 20249);
      },
    );

    test(
      'computes posting area HRA floors and children education allowances',
      () {
        final grade16OtherArea = sampleProfile.copyWith(
          payGrade: 16,
          basicSalary: 9300,
          pre2026Basic: 9300,
          postingArea: PostingArea.otherArea,
          childrenCount: 2,
          otherAllowance: 0,
        );
        final slip = ServiceCalculator.buildPayslip(
          profile: grade16OtherArea,
          deductions: const [],
          loans: const [],
          now: DateTime(2026, 12, 17),
        );
        // Grade 16 (9300 -> 21100), anchor Jun 1 2026 -> Jul 1 2026 inc (9770) * ~1.778 = 17370
        expect(slip.basicSalary, greaterThan(15000));
        // HRA before 2028 stays on 9300 * 50% = 4650
        expect(slip.houseRentAllowance, 4650);
        expect(slip.educationAllowance, 1000);
        expect(slip.tiffinAllowance, 200);
      },
    );

    test('tracks 20-day casual leave and calculates leave encashment', () {
      final leaves = [
        LeaveRecord(
          id: '1',
          type: LeaveType.casual,
          startDate: DateTime(2026, 3, 1),
          days: 4,
          reason: 'জরুরি',
        ),
      ];
      final used = ServiceCalculator.casualLeaveUsedInYear(leaves, 2026);
      expect(used, 4);

      final encashment = ServiceCalculator.calculateLeaveEncashment(
        basicSalary: 30000,
        eligibleDays: 90,
      );
      expect(encashment, 90000);
    });

    test(
      'auto-advances basic salary across fiscal years (July 1) for private scale',
      () {
        final privateEmp = sampleProfile.copyWith(
          organizationType: OrganizationType.private,
          payGrade: 0,
          basicSalary: 20000,
          customIncrementRate: 5.0,
          joiningDate: DateTime(2025, 1, 1),
          createdAt: DateTime(2025, 1, 1),
        );
        final effective = ServiceCalculator.effectiveBasicSalary(
          privateEmp,
          now: DateTime(2026, 8, 1),
        );
        expect(effective, 21000);
      },
    );

    test(
      'generates auto reminders for salary, recreation, increment, and loans',
      () {
        final reminders = ServiceCalculator.generateAutoReminders(
          profile: sampleProfile,
          loans: const [
            LoanItem(
              id: 'l1',
              title: 'হোম লোন',
              totalAmount: 100000,
              monthlyInstallment: 5000,
              totalInstallments: 20,
              paidInstallments: 10,
            ),
          ],
          now: DateTime(2026, 6, 15),
        );
        expect(reminders.length, 5);
      },
    );

    test('estimates annual tax and GPF savings cleanly', () {
      final res = ServiceCalculator.estimateAnnualTaxAndGpf(
        monthlyBasic: 30000,
        monthlyGross: 45000,
        gpfPercent: 10,
      );
      expect(res.annualGross, 540000);
      expect(res.annualGpf, 36000);
      // 540,000 - 350,000 = 190,000 taxable -> 100k*5% (5,000) + 90k*10% (9,000) = 14,000
      expect(res.annualTax, 14000);
    });

    test(
      'computes Bangladesh govt TDS slabs and 5,000 minimum tax accurately',
      () {
        // 26,000 basic under 3,75,000 limit: 26,000 * 14.2 = 3,69,200 -> 0 tax
        final at26k = ServiceCalculator.calculateBangladeshIncomeTax(
          monthlyBasic: 26000,
          monthlyGross: 40000,
          organizationType: OrganizationType.government,
          taxFreeThreshold: 375000,
        );
        expect(at26k.annualTaxableIncome, 369200);
        expect(at26k.annualTax, 0);
        expect(at26k.monthlyTax, 0);

        // 30,080 basic under 3,75,000 limit -> 4,27,136 -> minimum 5,000/yr = 417/mo
        final at30k = ServiceCalculator.calculateBangladeshIncomeTax(
          monthlyBasic: 30080,
          monthlyGross: 42783,
          organizationType: OrganizationType.government,
          taxFreeThreshold: 375000,
        );
        expect(at30k.annualTaxableIncome, 427136);
        expect(at30k.minimumTaxApplied, true);
        expect(at30k.annualTax, 5000);
        expect(at30k.monthlyTax, 417);
      },
    );

    test(
      'automatically adds 417 monthly Income Tax TDS to payslip for 30,080 basic',
      () {
        final autoTaxProfile = sampleProfile.copyWith(
          payGrade: 10,
          basicSalary: 30080,
          pre2026Basic: 19460,
          postingArea: PostingArea.dhakaCity,
          childrenCount: 1,
          medicalAllowance: 1500,
          otherAllowance: 0,
          autoIncomeTax: true,
          createdAt: DateTime(2026, 12, 1),
        );
        final slip = ServiceCalculator.buildPayslip(
          profile: autoTaxProfile,
          deductions: const [],
          loans: const [],
          now: DateTime(2026, 12, 17),
        );
        expect(slip.totalDeductions, 417);
        expect(slip.deductionLines.any((l) => l.amount == 417), isTrue);
      },
    );

    test('generates valid PDF payslip bytes', () async {
      final slip = ServiceCalculator.buildPayslip(
        profile: sampleProfile,
        deductions: const [],
        loans: const [],
        now: DateTime(2026, 6, 15),
      );
      final bytes = await PayslipPdfService.buildPayslipPdf(
        profile: sampleProfile,
        payslip: slip,
      );
      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test(
      'projects GPF compound corpus and generates iBAS++ Fixation PDF',
      () async {
        final gpf = ServiceCalculator.projectGpfFund(
          monthlyBasic: 30080,
          yearsRemaining: 10,
          gpfPercent: 10,
          currentBalance: 100000,
        );
        expect(gpf.totalPrincipal, greaterThan(450000));
        expect(gpf.totalInterest, greaterThan(400000));
        expect(gpf.closingBalance, greaterThan(gpf.totalPrincipal));

        final userProfile = sampleProfile.copyWith(
          payGrade: 10,
          basicSalary: 30080,
          pre2026Basic: 19460,
          postingArea: PostingArea.dhakaCity,
          childrenCount: 1,
          otherAllowance: 0,
          createdAt: DateTime(2026, 12, 17),
        );
        final jan2028Slip = ServiceCalculator.buildPayslip(
          profile: userProfile,
          deductions: const [],
          loans: const [],
          now: DateTime(2028, 1, 1),
        );
        final fixationBytes = await PayslipPdfService.buildIbasFixationPdf(
          profile: userProfile,
          jan2028Slip: jan2028Slip,
        );
        expect(fixationBytes.length, greaterThan(500));
        expect(String.fromCharCodes(fixationBytes.take(4)), '%PDF');
      },
    );

    test(
      'calculates Arrear Salary Report, Bonuses, Career, Holidays, and TA/DA cleanly',
      () async {
        final userProfile = sampleProfile.copyWith(
          payGrade: 10,
          basicSalary: 30080,
          pre2026Basic: 19460,
          postingArea: PostingArea.dhakaCity,
          childrenCount: 1,
          otherAllowance: 0,
          createdAt: DateTime(2026, 12, 17),
        );

        // 6 months (Jul 2026 - Dec 2026): due basic 30,080 vs drawn 19,460 -> 10,620 * 6 = 63,720
        final arrear = ServiceCalculator.calculateArrearReport(
          profile: userProfile,
          fromMonth: DateTime(2026, 7, 1),
          toMonth: DateTime(2026, 12, 1),
          drawnBasicSalary: 19460,
        );
        expect(arrear.rows.length, 6);
        expect(arrear.totalBasicArrear, 63720);
        expect(arrear.totalArrear, 63720);

        final arrearPdf = await PayslipPdfService.buildArrearReportPdf(
          profile: userProfile,
          fromMonth: DateTime(2026, 7, 1),
          toMonth: DateTime(2026, 12, 1),
          rows: arrear.rows,
          totalBasicArrear: arrear.totalBasicArrear,
          totalAllowanceArrear: arrear.totalAllowanceArrear,
          totalArrear: arrear.totalArrear,
        );
        expect(String.fromCharCodes(arrearPdf.take(4)), '%PDF');

        // Festival bonuses + Boishakhi (on 30,080 in Dec 2026 -> 30,080*2 + 6,016 = 66,176)
        final bonuses = ServiceCalculator.calculateAnnualBonuses(
          userProfile,
          now: DateTime(2026, 12, 17),
        );
        expect(bonuses.eidBonusEach, 30080);
        expect(bonuses.boishakhiAllowance, 6016);
        expect(bonuses.annualBonusTotal, 66176);

        // Career milestones + Govt holidays
        final milestones = ServiceCalculator.buildCareerMilestones(
          userProfile,
          isBn: false,
        );
        expect(milestones.length, greaterThanOrEqualTo(7));
        expect(BdPayScaleData.govtHolidays.length, greaterThanOrEqualTo(15));

        // TA/DA Tour bill (Grade 10 City Corp -> DA 750 * 1.25 = 938/day)
        final tada = ServiceCalculator.calculateTaDa(
          payGrade: 10,
          distanceKm: 200,
          haltDays: 3,
          isCityCorp: true,
          hotelExpense: 3000,
        );
        expect(tada.dailyAllowanceRate, 938);
        expect(tada.totalDailyAllowance, 2814);
        expect(tada.travelAllowance, 1600);
        expect(tada.hotelClaim, 3000);
        expect(tada.totalClaim, 7414);

        // Recreation Leave future schedule cycles before PRL
        final schedule = ServiceCalculator.calculateUpcomingRecreationCycles(
          userProfile,
          now: DateTime(2026, 12, 17),
        );
        expect(schedule.completedCount, 2);
        expect(schedule.remainingCount, greaterThanOrEqualTo(5));
        expect(schedule.cycles.any((c) => c.isNext && !c.isCompleted), isTrue);

        final tadaPdf = await PayslipPdfService.buildTaDaBillPdf(
          profile: userProfile,
          distanceKm: 200,
          haltDays: 3,
          isCityCorp: true,
          daRate: tada.dailyAllowanceRate,
          totalDa: tada.totalDailyAllowance,
          travelTa: tada.travelAllowance,
          hotelClaim: tada.hotelClaim,
          totalClaim: tada.totalClaim,
        );
        expect(String.fromCharCodes(tadaPdf.take(4)), '%PDF');
      },
    );
  });
}
