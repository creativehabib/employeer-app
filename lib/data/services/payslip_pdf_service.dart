import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../domain/models/employee_profile.dart';
import '../../domain/models/monthly_payslip.dart';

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
    final generatedOn = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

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
                  _infoRow('Employee Name', _asciiSafe(profile.fullName, fallback: 'Employee')),
                  _infoRow('Email', profile.email),
                  _infoRow('Designation', _asciiSafe(profile.designation, fallback: 'Staff')),
                  _infoRow('Organization', _asciiSafe(profile.organizationName, fallback: 'Organization')),
                  _infoRow('Category / Grade', '${profile.organizationType.labelEn} | Grade ${profile.payGrade == 0 ? 'Custom' : profile.payGrade}'),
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
              _tableRow('Education Allowance', _bdt(payslip.educationAllowance)),
            if (payslip.tiffinAllowance > 0)
              _tableRow('Tiffin Allowance', _bdt(payslip.tiffinAllowance)),
            if (payslip.mobileAllowance > 0)
              _tableRow('Mobile Allowance', _bdt(payslip.mobileAllowance)),
            if (payslip.specialBenefitAllowance > 0)
              _tableRow('Special Benefit Allowance', _bdt(payslip.specialBenefitAllowance)),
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
                _asciiSafe(
                  '${l.label} (Loan EMI)',
                  fallback: 'Loan EMI',
                ),
                _bdt(l.amount),
              ),
            _summaryRow('Total Deductions', _bdt(payslip.totalDeductions), '#FDECEA'),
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
              style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9.5),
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
          pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10.5)),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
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
          pw.Text(left, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
          pw.Text(right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5)),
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
          pw.Text(left, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          pw.Text(right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
        ],
      ),
    );
  }
}
