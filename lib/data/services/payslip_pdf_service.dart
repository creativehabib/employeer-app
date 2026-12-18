import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../domain/models/employee_profile.dart';
import '../../domain/models/monthly_payslip.dart';
import '../../domain/use_cases/service_calculator.dart';
import 'bd_payscale_data.dart';

class PayslipPdfService {
  static String _bdt(double amount) {
    final formatted = NumberFormat('#,##0', 'en_US').format(amount.round());
    return 'BDT $formatted';
  }

  static Future<Uint8List> buildPayslipPdf({
    required EmployeeProfile profile,
    required MonthlyPayslip payslip,
  }) async {
    final doc = pw.Document();
    final monthLabel = DateFormat('MMMM yyyy').format(payslip.monthDate);
    final generatedOn = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(DateTime.now());

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#063B32'),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MONTHLY SALARY PAYSLIP',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Pay Period: $monthLabel${payslip.isNextMonthProjection ? ' (Projected)' : ''}',
                        style: const pw.TextStyle(
                          color: PdfColors.amber200,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Service Companion',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow(
                    'Employee Name',
                    _asciiSafe(profile.fullName, fallback: 'Employee'),
                  ),
                  _infoRow('Email', profile.email),
                  _infoRow(
                    'Designation',
                    _asciiSafe(profile.designation, fallback: 'Staff'),
                  ),
                  _infoRow(
                    'Organization',
                    _asciiSafe(
                      profile.organizationName,
                      fallback: 'Organization',
                    ),
                  ),
                  _infoRow(
                    'Category / Grade',
                    '${profile.organizationType.labelEn} | Grade ${profile.payGrade == 0 ? 'Custom' : profile.payGrade}',
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text(
              'EARNINGS',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#0C6B5B'),
              ),
            ),
            pw.SizedBox(height: 6),
            _tableHeader('Description', 'Amount'),
            _tableRow('Basic Salary', _bdt(payslip.basicSalary)),
            _tableRow(
              'House Rent Allowance (${payslip.houseRentPercent.toStringAsFixed(0)}%)',
              _bdt(payslip.houseRentAllowance),
            ),
            _tableRow('Medical Allowance', _bdt(payslip.medicalAllowance)),
            if (payslip.educationAllowance > 0)
              _tableRow(
                'Education Allowance',
                _bdt(payslip.educationAllowance),
              ),
            if (payslip.tiffinAllowance > 0)
              _tableRow('Tiffin Allowance', _bdt(payslip.tiffinAllowance)),
            if (payslip.mobileAllowance > 0)
              _tableRow('Mobile Allowance', _bdt(payslip.mobileAllowance)),
            if (payslip.specialBenefitAllowance > 0)
              _tableRow(
                'Special Benefit Allowance',
                _bdt(payslip.specialBenefitAllowance),
              ),
            if (payslip.otherAllowance > 0)
              _tableRow('Other Allowance', _bdt(payslip.otherAllowance)),
            _summaryRow('Gross Salary', _bdt(payslip.grossSalary), '#E6F3F0'),
            pw.SizedBox(height: 18),
            pw.Text(
              'DEDUCTIONS & LOAN EMIs',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.red800,
              ),
            ),
            pw.SizedBox(height: 6),
            _tableHeader('Deduction / Loan Item', 'Amount'),
            if (payslip.deductionLines.isEmpty && payslip.loanLines.isEmpty)
              _tableRow('No active deductions or loans', _bdt(0)),
            for (final d in payslip.deductionLines)
              _tableRow(
                _asciiSafe(
                  d.note == null ? d.label : '${d.label} (${d.note})',
                  fallback: 'Deduction',
                ),
                _bdt(d.amount),
              ),
            for (final l in payslip.loanLines)
              _tableRow(
                _asciiSafe('${l.label} (Loan EMI)', fallback: 'Loan EMI'),
                _bdt(l.amount),
              ),
            _summaryRow(
              'Total Deductions',
              _bdt(payslip.totalDeductions),
              '#FDECEA',
            ),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#0C6B5B'),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'NET PAYABLE SALARY',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    _bdt(payslip.netSalary),
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Text(
              'Generated on $generatedOn | Service Companion App',
              style: const pw.TextStyle(
                color: PdfColors.grey600,
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  /// Generates an official 9th National Pay Scale (2026-2028) iBAS++ Fixation
  /// and January 2028 Full Salary Projection PDF statement.
  static Future<Uint8List> buildIbasFixationPdf({
    required EmployeeProfile profile,
    required MonthlyPayslip jan2028Slip,
  }) async {
    final doc = pw.Document();
    final generatedOn = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(DateTime.now());
    final hasPre2026 =
        profile.pre2026Basic != null && profile.pre2026Basic! > 0;
    final ibas = hasPre2026
        ? BdPayScaleData.calculateIbasFixation(
            payGrade: profile.payGrade,
            basicOn30Jun2026: profile.pre2026Basic!,
          )
        : null;

    final phase1Basic =
        ibas?.phase1Jul2026Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2026, 7, 1),
        );
    final phase2Basic =
        ibas?.phase2Jan2027Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 1, 1),
        );
    final phase3Basic =
        ibas?.phase3Jul2027Base ??
        BdPayScaleData.phased2026Breakdown(
          base2015Basic: profile.basicSalary,
          payGrade: profile.payGrade,
          organizationType: profile.organizationType,
          asOf: DateTime(2027, 7, 1),
          anchorDate: profile.createdAt ?? profile.joiningDate,
          pre2026Basic: profile.pre2026Basic,
        ).fullTargetBasic;
    final jul2027IncBasic =
        ibas?.jul2027WithIncrement ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 7, 1),
        );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#063B32'),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'NATIONAL PAY SCALE 2026 (iBAS++ FORMAT)',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Phased Fixation (2026-2027) & Full Salary Projection (Jan 2028)',
                        style: const pw.TextStyle(
                          color: PdfColors.amber200,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Service Companion',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow(
                    'Employee Name',
                    _asciiSafe(profile.fullName, fallback: 'Employee'),
                  ),
                  _infoRow(
                    'Designation',
                    _asciiSafe(profile.designation, fallback: 'Staff'),
                  ),
                  _infoRow(
                    'Organization',
                    _asciiSafe(
                      profile.organizationName,
                      fallback: 'Organization',
                    ),
                  ),
                  _infoRow(
                    'Pay Grade / Posting Area',
                    'Grade ${profile.payGrade} | ${profile.postingArea.labelEn}',
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'PHASED BASIC PAY FIXATION (2026-2027)',
              style: pw.TextStyle(
                fontSize: 11.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#0C6B5B'),
              ),
            ),
            pw.SizedBox(height: 6),
            _tableHeader('Fixation Stage', 'Amount'),
            if (ibas != null) ...[
              _tableRow(
                '1) Basic Pay on 30-06-2026 (2015 Scale)',
                _bdt(ibas.basicOn30Jun2026),
              ),
              _tableRow(
                '2) 2015 Grade Start & Difference [1 - 2]',
                '${_bdt(ibas.oldGradeStart)} (Diff ${_bdt(ibas.difference)})',
              ),
              _tableRow(
                '3) 2026 Grade Start & Combined Amount',
                '${_bdt(ibas.newGradeStart)} (Total ${_bdt(ibas.combined)})',
              ),
              _tableRow(
                '4) 9th Scale Step & Jul 2026 Inc',
                '${_bdt(ibas.newScaleMatchingStep)} (+${_bdt(ibas.jul2026IncrementAmount)})',
              ),
              _tableRow('5) Total Phased Hike Gap', _bdt(ibas.totalHikeGap)),
            ],
            _tableRow(
              '01-07-2026 Payable Basic (Phase 1 + Jul Inc)',
              _bdt(phase1Basic),
            ),
            _tableRow('01-01-2027 Payable Basic (Phase 2)', _bdt(phase2Basic)),
            _tableRow(
              '01-07-2027 Phase 3 Base (100% Scale)',
              _bdt(phase3Basic),
            ),
            _summaryRow(
              '01-07-2027 Basic with Annual Increment',
              _bdt(jul2027IncBasic),
              '#E6F3F0',
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'FULL PAY & ALLOWANCES (AT A GLANCE - JAN 2028)',
              style: pw.TextStyle(
                fontSize: 11.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#0C6B5B'),
              ),
            ),
            pw.SizedBox(height: 6),
            _tableHeader('Component', 'Amount'),
            _tableRow(
              'Full Basic Pay (Jan 2028)',
              _bdt(jan2028Slip.basicSalary),
            ),
            _tableRow(
              'House Rent Allowance (${jan2028Slip.houseRentPercent.toStringAsFixed(0)}%)',
              _bdt(jan2028Slip.houseRentAllowance),
            ),
            _tableRow(
              'Medical Allowance (Sec 13)',
              _bdt(jan2028Slip.medicalAllowance),
            ),
            _tableRow(
              'Tiffin Allowance (Grades 11-20)',
              _bdt(jan2028Slip.tiffinAllowance),
            ),
            _tableRow('Mobile Allowance', _bdt(jan2028Slip.mobileAllowance)),
            _tableRow(
              'Education Allowance',
              _bdt(jan2028Slip.educationAllowance),
            ),
            if (jan2028Slip.otherAllowance > 0)
              _tableRow('Other Allowance', _bdt(jan2028Slip.otherAllowance)),
            _summaryRow(
              'GROSS MONTHLY SALARY (JAN 2028)',
              _bdt(jan2028Slip.grossSalary),
              '#D6F5E8',
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated: $generatedOn',
                  style: const pw.TextStyle(
                    color: PdfColors.grey600,
                    fontSize: 9,
                  ),
                ),
                pw.Text(
                  'National Pay Scale 2026 Official Projection',
                  style: const pw.TextStyle(
                    color: PdfColors.grey600,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  /// Generates an Arrear Salary (বকেয়া বেতন) statement PDF comparing due vs drawn
  /// salary across each month in [rows].
  static Future<Uint8List> buildArrearReportPdf({
    required EmployeeProfile profile,
    required DateTime fromMonth,
    required DateTime toMonth,
    required List<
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
    required double totalBasicArrear,
    required double totalAllowanceArrear,
    required double totalArrear,
  }) async {
    final doc = pw.Document();
    final periodLabel =
        '${DateFormat('MMM yyyy').format(fromMonth)} - ${DateFormat('MMM yyyy').format(toMonth)}';
    final generatedOn = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#063B32'),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'ARREAR SALARY STATEMENT',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Period: $periodLabel (${rows.length} Months)',
                      style: const pw.TextStyle(
                        color: PdfColors.amber200,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  'Service Companion',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _infoRow(
                  'Employee Name',
                  _asciiSafe(profile.fullName, fallback: 'Employee'),
                ),
                _infoRow(
                  'Designation',
                  _asciiSafe(profile.designation, fallback: 'Staff'),
                ),
                _infoRow(
                  'Organization',
                  _asciiSafe(
                    profile.organizationName,
                    fallback: 'Organization',
                  ),
                ),
                _infoRow(
                  'Pay Grade / Area',
                  'Grade ${profile.payGrade} | ${profile.postingArea.labelEn}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          _tableHeader('Month (Due vs Drawn Basic)', 'Arrear'),
          for (final r in rows)
            _tableRow(
              '${DateFormat('MMM yyyy').format(r.month)} (${_bdt(r.dueBasic)} - ${_bdt(r.drawnBasic)})',
              _bdt(r.monthArrear),
            ),
          pw.SizedBox(height: 10),
          _tableRow('Total Basic Arrear', _bdt(totalBasicArrear)),
          if (totalAllowanceArrear > 0)
            _tableRow('Allowance Differential', _bdt(totalAllowanceArrear)),
          _summaryRow('NET PAYABLE ARREAR', _bdt(totalArrear), '#D6F5E8'),
          pw.SizedBox(height: 16),
          pw.Text(
            'Generated: $generatedOn',
            style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Generates a Bangladesh Govt Tour TA/DA Claim Bill PDF.
  static Future<Uint8List> buildTaDaBillPdf({
    required EmployeeProfile profile,
    required double distanceKm,
    required int haltDays,
    required bool isCityCorp,
    required double daRate,
    required double totalDa,
    required double travelTa,
    required double hotelClaim,
    required double totalClaim,
  }) async {
    final doc = pw.Document();
    final generatedOn = DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(DateTime.now());

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#063B32'),
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'OFFICIAL TOUR TA / DA BILL',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Travel & Daily Allowance Summary',
                        style: const pw.TextStyle(
                          color: PdfColors.amber200,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Service Companion',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow(
                    'Employee Name',
                    _asciiSafe(profile.fullName, fallback: 'Employee'),
                  ),
                  _infoRow(
                    'Designation',
                    _asciiSafe(profile.designation, fallback: 'Staff'),
                  ),
                  _infoRow(
                    'Organization',
                    _asciiSafe(
                      profile.organizationName,
                      fallback: 'Organization',
                    ),
                  ),
                  _infoRow(
                    'Pay Grade',
                    'Grade ${profile.payGrade} (${isCityCorp ? 'City Corp' : 'General'})',
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            _tableHeader('Tour Expense Item', 'Amount'),
            _tableRow(
              'Daily Allowance ($haltDays days x ${_bdt(daRate)})',
              _bdt(totalDa),
            ),
            _tableRow(
              'Travel Mileage (${distanceKm.toStringAsFixed(0)} km)',
              _bdt(travelTa),
            ),
            _tableRow('Admissible Hotel Accommodation', _bdt(hotelClaim)),
            _summaryRow('TOTAL CLAIMABLE TA / DA', _bdt(totalClaim), '#D6F5E8'),
            pw.Spacer(),
            pw.Text(
              'Generated: $generatedOn',
              style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  /// Helvetica only renders Latin/ASCII characters; keeps non-Latin names clean
  /// by stripping unsupported code points or falling back to a readable label.
  static String _asciiSafe(String input, {required String fallback}) {
    final filtered = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 32 && rune <= 126) {
        filtered.writeCharCode(rune);
      }
    }
    final cleaned = filtered.toString().trim();
    return cleaned.isEmpty ? fallback : cleaned;
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10.5),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableHeader(String left, String right) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      color: PdfColors.grey200,
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            left,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5),
          ),
          pw.Text(
            right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableRow(String left, String right) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(left, style: const pw.TextStyle(fontSize: 10.5)),
          pw.Text(right, style: const pw.TextStyle(fontSize: 10.5)),
        ],
      ),
    );
  }

  static pw.Widget _summaryRow(String left, String right, String bgHex) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: PdfColor.fromHex(bgHex),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            left,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
          pw.Text(
            right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
