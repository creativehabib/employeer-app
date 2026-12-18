import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/deduction_item.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/loan_item.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  bool _showNextMonth = false;
  bool _earningsExpanded = true;
  bool _deductionsExpanded = true;

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)),
      );
  }

  void _copyPayslip(MonthlyPayslip slip) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final p = widget.viewModel.profile;
    final buffer = StringBuffer()
      ..writeln(
        '===== ${lang.tr('Monthly Payslip', 'মাসিক পে-স্লিপ')} (${BnFormatters.monthYear(slip.monthDate, isBn: bn)}) =====',
      )
      ..writeln('${lang.tr('Name', 'নাম')}: ${p.fullName}')
      ..writeln('${lang.tr('Designation', 'পদবি')}: ${p.designation}')
      ..writeln(
        '${lang.tr('Organization', 'প্রতিষ্ঠান')}: ${p.organizationName}',
      )
      ..writeln('------------------------------------')
      ..writeln(
        '${lang.tr('Basic Salary', 'মূল বেতন')}: ${BnFormatters.taka(slip.basicSalary, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('House Rent', 'বাড়িভাড়া ভাতা')} (${BnFormatters.number(slip.houseRentPercent, isBn: bn)}%): ${BnFormatters.taka(slip.houseRentAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Medical', 'চিকিৎসা ভাতা')}: ${BnFormatters.taka(slip.medicalAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা')}: ${BnFormatters.taka(slip.educationAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Mobile Allowance', 'মোবাইল ভাতা')}: ${BnFormatters.taka(slip.mobileAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Special Benefit', 'বিশেষ সুবিধা')}: ${BnFormatters.taka(slip.specialBenefitAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Other', 'অন্যান্য ভাতা')}: ${BnFormatters.taka(slip.otherAllowance + slip.tiffinAllowance, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Gross Salary', 'মোট বেতন')}: ${BnFormatters.taka(slip.grossSalary, isBn: bn)}',
      )
      ..writeln('------------------------------------')
      ..writeln(lang.tr('Deductions & Loans:', 'কর্তন ও লোন:'));

    for (final d in slip.deductionLines) {
      buffer.writeln('- ${d.label}: ${BnFormatters.taka(d.amount, isBn: bn)}');
    }
    for (final l in slip.loanLines) {
      buffer.writeln(
        '- ${l.label} (${l.note ?? ''}): ${BnFormatters.taka(l.amount, isBn: bn)}',
      );
    }
    buffer
      ..writeln(
        '${lang.tr('Total Deductions', 'মোট কর্তন')}: ${BnFormatters.taka(slip.totalDeductions, isBn: bn)}',
      )
      ..writeln(
        '${lang.tr('Net Payable', 'হাতে পাওয়া নিট বেতন')}: ${BnFormatters.taka(slip.netSalary, isBn: bn)}',
      );

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    _toast(lang.tr('Payslip copied to clipboard', 'পে-স্লিপ কপি করা হয়েছে'));
  }

  Future<void> _downloadPdf(MonthlyPayslip slip) async {
    final lang = widget.languageController;
    try {
      final bytes = await PayslipPdfService.buildPayslipPdf(
        profile: widget.viewModel.profile,
        payslip: slip,
      );
      final fileName =
          'payslip_${slip.monthDate.year}_${slip.monthDate.month.toString().padLeft(2, '0')}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: fileName);
      _toast(
        lang.tr(
          'Payslip PDF ready to download/share ($fileName)',
          'পে-স্লিপ পিডিএফ ডাউনলোড/শেয়ারের জন্য প্রস্তুত ($fileName)',
        ),
      );
    } catch (e) {
      _toast(
        lang.tr('Failed to generate PDF: $e', 'পিডিএফ তৈরি করা যায়নি: $e'),
      );
    }
  }

  Future<void> _downloadIbasFixationPdf() async {
    final lang = widget.languageController;
    try {
      final jan2028Slip = widget.viewModel.jan2028Payslip(isBn: lang.isBn);
      final bytes = await PayslipPdfService.buildIbasFixationPdf(
        profile: widget.viewModel.profile,
        jan2028Slip: jan2028Slip,
      );
      const fileName = 'ibas_payscale_2026_2028_fixation.pdf';
      await Printing.sharePdf(bytes: bytes, filename: fileName);
      _toast(
        lang.tr(
          'iBAS++ Fixation Sheet ready ($fileName)',
          'iBAS++ ফিক্সেশন শিট ডাউনলোড/শেয়ারের জন্য প্রস্তুত ($fileName)',
        ),
      );
    } catch (e) {
      _toast(
        lang.tr(
          'Failed to generate iBAS++ PDF: $e',
          'iBAS++ পিডিএফ তৈরি করা যায়নি: $e',
        ),
      );
    }
  }

  Future<void> _showDeductionDialog({DeductionItem? existing}) async {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final initialValueText = existing == null
        ? ''
        : (existing.value % 1 == 0
              ? existing.value.toInt().toString()
              : existing.value.toString());
    final valueCtrl = TextEditingController(text: initialValueText);
    var valueType = existing?.valueType ?? DeductionValueType.fixed;

    final saved = await showDialog<DeductionItem>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(
            existing == null
                ? lang.tr('Add Deduction Item', 'নতুন কর্তন (Deduction) যোগ')
                : lang.tr('Edit Deduction Item', 'কর্তন (Deduction) সম্পাদনা'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: lang.tr(
                    'Category (e.g. GPF, Tax)',
                    'খাতের নাম (যেমন: GPF, আয়কর)',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DeductionValueType>(
                initialValue: valueType,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: lang.tr('Calculation Type', 'হিসাবের ধরন'),
                ),
                items: DeductionValueType.values
                    .map(
                      (t) =>
                          DropdownMenuItem(value: t, child: Text(t.label(bn))),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => valueType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valueCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTypography.amount(context, fontSize: 15),
                decoration: InputDecoration(
                  labelText: valueType == DeductionValueType.fixed
                      ? lang.tr('Amount (৳)', 'পরিমাণ (৳)')
                      : lang.tr(
                          'Percentage of Basic (%)',
                          'মূল বেতনের শতকরা (%)',
                        ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                final val = double.tryParse(valueCtrl.text.trim()) ?? 0;
                if (title.isEmpty || val <= 0) return;
                Navigator.pop(
                  context,
                  DeductionItem(
                    id:
                        existing?.id ??
                        'ded_${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    value: val,
                    valueType: valueType,
                    isActive: existing?.isActive ?? true,
                  ),
                );
              },
              child: Text(lang.tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );

    if (saved != null) {
      await widget.viewModel.addOrUpdateDeduction(saved);
      _toast(
        existing == null
            ? lang.tr('Deduction added', 'কর্তনের খাত যুক্ত হয়েছে')
            : lang.tr('Deduction updated', 'কর্তনের খাত আপডেট হয়েছে'),
      );
    }
  }

  Future<void> _showAddLoanDialog() async {
    final lang = widget.languageController;
    final titleCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final emiCtrl = TextEditingController();
    final totalInstCtrl = TextEditingController(text: '24');
    final paidInstCtrl = TextEditingController(text: '0');

    final saved = await showDialog<LoanItem>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          lang.tr('Add Institutional Loan', 'নতুন প্রাতিষ্ঠানিক লোন যোগ'),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: lang.tr(
                    'Loan Title (e.g. Home / Bike Loan)',
                    'লোনের নাম (যেমন: গৃহনির্মাণ / মোটরসাইকেল)',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: totalCtrl,
                keyboardType: TextInputType.number,
                style: AppTypography.amount(context, fontSize: 15),
                decoration: InputDecoration(
                  labelText: lang.tr('Total Loan Amount (৳)', 'মোট লোন (৳)'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emiCtrl,
                keyboardType: TextInputType.number,
                style: AppTypography.amount(context, fontSize: 15),
                decoration: InputDecoration(
                  labelText: lang.tr(
                    'Monthly Installment / EMI (৳)',
                    'মাসিক কিস্তি / EMI (৳)',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: totalInstCtrl,
                      keyboardType: TextInputType.number,
                      style: AppTypography.amount(context, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: lang.tr('Total EMIs', 'মোট কিস্তি'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: paidInstCtrl,
                      keyboardType: TextInputType.number,
                      style: AppTypography.amount(context, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: lang.tr('Paid EMIs', 'পরিশোধিত'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final total = double.tryParse(totalCtrl.text) ?? 0;
              final emi = double.tryParse(emiCtrl.text) ?? 0;
              final totalInst = int.tryParse(totalInstCtrl.text) ?? 12;
              final paidInst = int.tryParse(paidInstCtrl.text) ?? 0;
              if (title.isEmpty || emi <= 0 || totalInst <= 0) return;
              Navigator.pop(
                context,
                LoanItem(
                  id: 'loan_${DateTime.now().millisecondsSinceEpoch}',
                  title: title,
                  totalAmount: total > 0 ? total : emi * totalInst,
                  monthlyInstallment: emi,
                  totalInstallments: totalInst,
                  paidInstallments: paidInst.clamp(0, totalInst),
                ),
              );
            },
            child: Text(lang.tr('Save', 'সংরক্ষণ')),
          ),
        ],
      ),
    );

    if (saved != null) {
      await widget.viewModel.addOrUpdateLoan(saved);
      _toast(lang.tr('Loan deduction added', 'লোন ডিডাকশন যুক্ত হয়েছে'));
    }
  }

  Future<void> _confirmDeleteDeduction(DeductionItem item) async {
    final lang = widget.languageController;
    final confirmed = await ConfirmationBottomSheet.show(
      context: context,
      title: lang.tr('Remove Deduction?', 'কর্তনের খাত মুছে ফেলবেন?'),
      message: lang.tr(
        'Remove "${item.title}" from your monthly payslip deductions?',
        '"${item.title}" খাতটি আপনার মাসিক পে-স্লিপ কর্তন তালিকা থেকে মুছে ফেলবেন?',
      ),
      confirmLabel: lang.tr('Remove', 'মুছুন'),
      cancelLabel: lang.tr('Cancel', 'বাতিল'),
    );
    if (!confirmed) return;
    await widget.viewModel.deleteDeduction(item.id);
    _toast(lang.tr('Deduction removed', 'কর্তন মুছে ফেলা হয়েছে'));
  }

  Future<void> _confirmDeleteLoan(LoanItem loan) async {
    final lang = widget.languageController;
    final confirmed = await ConfirmationBottomSheet.show(
      context: context,
      title: lang.tr('Remove Loan Record?', 'লোন রেকর্ড মুছে ফেলবেন?'),
      message: lang.tr(
        'Remove "${loan.title}" and stop tracking its remaining EMIs?',
        '"${loan.title}" লোনটি তালিকা থেকে মুছে ফেলবেন?',
      ),
      confirmLabel: lang.tr('Remove', 'মুছুন'),
      cancelLabel: lang.tr('Cancel', 'বাতিল'),
    );
    if (!confirmed) return;
    await widget.viewModel.deleteLoan(loan.id);
    _toast(lang.tr('Loan removed', 'লোন মুছে ফেলা হয়েছে'));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.viewModel,
        widget.languageController,
      ]),
      builder: (context, _) {
        final vm = widget.viewModel;
        final lang = widget.languageController;
        final bn = lang.isBn;
        final tokens = context.tokens;
        final slip = vm.payslip(forNextMonth: _showNextMonth, isBn: bn);
        final inc = vm.nextIncrement;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            // 1. Month toggle
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(
                    lang.tr('Current Month', 'চলতি মাস'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  icon: const Icon(Icons.receipt_long_rounded),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(
                    lang.tr('Next Month', 'আগামী মাস'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  icon: const Icon(Icons.upcoming_rounded),
                ),
              ],
              selected: {_showNextMonth},
              onSelectionChanged: (s) =>
                  setState(() => _showNextMonth = s.first),
            ),
            const SizedBox(height: 14),

            // 2. Prominent Net Payable Summary Header Card
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tokens.deep, tokens.primary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: tokens.deep.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.tr('Monthly Payslip', 'মাসিক পে-স্লিপ'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${BnFormatters.monthYear(slip.monthDate, isBn: bn)}${vm.profile.organizationName.trim().isNotEmpty ? ' • ${vm.profile.organizationName.trim()}' : ''}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: lang.tr('Download PDF', 'পিডিএফ ডাউনলোড'),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _downloadPdf(slip),
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: lang.tr('Copy Payslip', 'পে-স্লিপ কপি'),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _copyPayslip(slip),
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    lang.tr('Net Payable Salary', 'হাতে পাওয়া নিট বেতন'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    BnFormatters.taka(slip.netSalary, isBn: bn),
                    style: AppTypography.tabular(
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr('Gross Pay', 'মোট বেতন'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                BnFormatters.taka(slip.grossSalary, isBn: bn),
                                style: AppTypography.tabular(
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.tr('Deductions', 'মোট কর্তন'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  BnFormatters.takaExact(
                                    slip.totalDeductions,
                                    isBn: bn,
                                  ),
                                  style: AppTypography.tabular(
                                    const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Detailed Earnings & Deductions Financial Statement Card
            AppSurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: () =>
                        setState(() => _earningsExpanded = !_earningsExpanded),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          StatusBadge(
                            label: lang.tr('Earnings', 'আয় ও ভাতা'),
                            tone: AppStatusTone.success,
                            icon: Icons.trending_up_rounded,
                          ),
                          const Spacer(),
                          Text(
                            BnFormatters.taka(slip.grossSalary, isBn: bn),
                            style: AppTypography.amount(
                              context,
                              fontSize: 15,
                              color: tokens.success,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _earningsExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_earningsExpanded) ...[
                    const SizedBox(height: 10),
                    _StatementTableRow(
                      label:
                          '${lang.tr('Basic Salary', 'মূল বেতন')} (${inc.gradeTitle(bn)})',
                      amount: slip.basicSalary,
                      isBn: bn,
                      tinted: true,
                    ),
                    _StatementTableRow(
                      label:
                          '${lang.tr('House Rent', 'বাড়িভাড়া ভাতা')} (${BnFormatters.number(slip.houseRentPercent, isBn: bn)}%)',
                      amount: slip.houseRentAllowance,
                      isBn: bn,
                    ),
                    _StatementTableRow(
                      label: lang.tr('Medical Allowance', 'চিকিৎসা ভাতা'),
                      amount: slip.medicalAllowance,
                      isBn: bn,
                      tinted: true,
                    ),
                    if (slip.educationAllowance > 0)
                      _StatementTableRow(
                        label: lang.tr(
                          'Education Allowance',
                          'শিক্ষা সহায়ক ভাতা',
                        ),
                        amount: slip.educationAllowance,
                        isBn: bn,
                      ),
                    if (slip.tiffinAllowance > 0)
                      _StatementTableRow(
                        label: lang.tr('Tiffin Allowance', 'টিফিন ভাতা'),
                        amount: slip.tiffinAllowance,
                        isBn: bn,
                        tinted: true,
                      ),
                    if (slip.mobileAllowance > 0)
                      _StatementTableRow(
                        label: lang.tr('Mobile Allowance', 'মোবাইল ভাতা'),
                        amount: slip.mobileAllowance,
                        isBn: bn,
                      ),
                    if (slip.specialBenefitAllowance > 0)
                      _StatementTableRow(
                        label: lang.tr(
                          'Special Benefit (2025-26)',
                          'বিশেষ সুবিধা ভাতা',
                        ),
                        amount: slip.specialBenefitAllowance,
                        isBn: bn,
                        tinted: true,
                      ),
                    if (slip.otherAllowance > 0)
                      _StatementTableRow(
                        label: lang.tr('Other Allowance', 'অন্যান্য ভাতা'),
                        amount: slip.otherAllowance,
                        isBn: bn,
                      ),
                    const SizedBox(height: 6),
                    _StatementTotalBanner(
                      label: lang.tr('Gross Salary', 'মোট বেতন (Gross)'),
                      amountText: BnFormatters.taka(slip.grossSalary, isBn: bn),
                      fg: tokens.primary,
                      bg: tokens.softTint,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Divider(height: 1, color: tokens.border),
                  const SizedBox(height: 14),

                  // Deductions sub-statement
                  InkWell(
                    onTap: () => setState(
                      () => _deductionsExpanded = !_deductionsExpanded,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          StatusBadge(
                            label: lang.tr(
                              'Deductions & Loan EMIs',
                              'কর্তন ও লোন ডিডাকশন',
                            ),
                            tone: AppStatusTone.error,
                            icon: Icons.remove_circle_outline_rounded,
                          ),
                          const Spacer(),
                          Text(
                            BnFormatters.takaExact(
                              slip.totalDeductions,
                              isBn: bn,
                            ),
                            style: AppTypography.amount(
                              context,
                              fontSize: 15,
                              color: tokens.error,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _deductionsExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_deductionsExpanded) ...[
                    const SizedBox(height: 10),
                    if (slip.deductionLines.isEmpty && slip.loanLines.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          lang.tr(
                            'No active deductions or loans.',
                            'কোনো সক্রিয় কর্তন বা লোন নেই।',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    for (var i = 0; i < slip.deductionLines.length; i++)
                      _StatementTableRow(
                        label: slip.deductionLines[i].note == null
                            ? slip.deductionLines[i].label
                            : '${slip.deductionLines[i].label} (${slip.deductionLines[i].note})',
                        amount: -slip.deductionLines[i].amount,
                        isBn: bn,
                        amountColor: tokens.error,
                        exactCents: true,
                        tinted: i.isEven,
                      ),
                    for (var i = 0; i < slip.loanLines.length; i++)
                      _StatementTableRow(
                        label:
                            '${slip.loanLines[i].label}${slip.loanLines[i].note != null && slip.loanLines[i].note!.isNotEmpty ? ' (${slip.loanLines[i].note})' : ''}',
                        amount: -slip.loanLines[i].amount,
                        isBn: bn,
                        amountColor: tokens.warning,
                        tinted: (slip.deductionLines.length + i).isEven,
                      ),
                    const SizedBox(height: 6),
                    _StatementTotalBanner(
                      label: lang.tr('Total Deductions', 'মোট কর্তন'),
                      amountText: BnFormatters.takaExact(
                        slip.totalDeductions,
                        isBn: bn,
                      ),
                      fg: tokens.error,
                      bg: tokens.errorSoft,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _StatementTotalBanner(
                    label: lang.tr('Net Payable Salary', 'হাতে পাওয়া নিট বেতন'),
                    amountText: BnFormatters.taka(slip.netSalary, isBn: bn),
                    fg: tokens.deep,
                    bg: tokens.softTint,
                    large: true,
                  ),
                ],
              ),
            ),

            // 4. 9th Pay Scale Roadmap Timeline + Jan 2028 Fixation
            if (vm.profile.organizationType != OrganizationType.private &&
                vm.profile.payGrade > 0) ...[
              const SizedBox(height: 18),
              _IbasRoadmapCard(
                profile: vm.profile,
                jan2028Slip: vm.jan2028Payslip(isBn: bn),
                lang: lang,
                isBn: bn,
                onDownloadPdf: _downloadIbasFixationPdf,
              ),
            ],

            // 5. Organization Deductions (Compact Grouped Card)
            const SizedBox(height: 22),
            AppSectionHeader(
              title: lang.tr(
                'Organization Deductions',
                'প্রতিষ্ঠানভিত্তিক কর্তনের খাত',
              ),
              icon: Icons.tune_outlined,
              trailing: FilledButton.tonalIcon(
                onPressed: () => _showDeductionDialog(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                label: Text(lang.tr('Add', 'যোগ করুন')),
              ),
            ),
            const SizedBox(height: 10),
            if (vm.deductions.isEmpty)
              AppSurfaceCard(
                child: AppEmptyState(
                  icon: Icons.receipt_outlined,
                  title: lang.tr(
                    'No deduction items added',
                    'কোনো কর্তনের খাত যুক্ত নেই',
                  ),
                  subtitle: lang.tr(
                    'Add GPF, benevolent fund, or tax items to reflect in monthly payslips.',
                    'মাসিক পে-স্লিপে দেখাতে জিপিএফ, কল্যাণ তহবিল বা অন্যান্য কর্তন যোগ করুন।',
                  ),
                ),
              )
            else
              AppSurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < vm.deductions.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: tokens.border),
                      _DeductionGroupRow(
                        item: vm.deductions[i],
                        computedAmount: vm.deductions[i].computeAmount(
                          slip.basicSalary,
                        ),
                        bn: bn,
                        lang: lang,
                        onToggle: () async {
                          await vm.toggleDeduction(vm.deductions[i].id);
                          _toast(
                            lang.tr(
                              '${vm.deductions[i].title} updated',
                              '${vm.deductions[i].title} আপডেট করা হয়েছে',
                            ),
                          );
                        },
                        onEdit: () =>
                            _showDeductionDialog(existing: vm.deductions[i]),
                        onDelete: () =>
                            _confirmDeleteDeduction(vm.deductions[i]),
                      ),
                    ],
                  ],
                ),
              ),

            // 6. Loans & EMI Management
            const SizedBox(height: 22),
            AppSectionHeader(
              title: lang.tr(
                'Loans & EMI Management',
                'লোন ও কিস্তি (EMI) ম্যানেজমেন্ট',
              ),
              icon: Icons.credit_score_outlined,
              trailing: FilledButton.tonalIcon(
                onPressed: _showAddLoanDialog,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.add_card_rounded, size: 17),
                label: Text(lang.tr('Add Loan', 'লোন যোগ')),
              ),
            ),
            const SizedBox(height: 10),
            if (vm.loans.isEmpty)
              AppSurfaceCard(
                child: AppEmptyState(
                  icon: Icons.account_balance_outlined,
                  title: lang.tr(
                    'No loans added yet.',
                    'কোনো লোন যুক্ত করা হয়নি।',
                  ),
                  subtitle: lang.tr(
                    'Track home, motorcycle, or office advances with monthly EMI progress.',
                    'মাসিক কিস্তির অগ্রগতি ট্র্যাক করতে গৃহ বা প্রাতিষ্ঠানিক লোন যোগ করুন।',
                  ),
                ),
              ),
            for (final loan in vm.loans)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LoanCard(
                  loan: loan,
                  bn: bn,
                  lang: lang,
                  onPayEmi: () async {
                    await vm.markLoanInstallmentPaid(loan.id);
                    _toast(
                      lang.tr('1 EMI marked paid', '১টি কিস্তি পরিশোধিত হয়েছে'),
                    );
                  },
                  onDelete: () => _confirmDeleteLoan(loan),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StatementTableRow extends StatelessWidget {
  const _StatementTableRow({
    required this.label,
    required this.amount,
    required this.isBn,
    this.amountColor,
    this.exactCents = false,
    this.tinted = false,
  });

  final String label;
  final double amount;
  final bool isBn;
  final Color? amountColor;
  final bool exactCents;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final prefix = amount < 0 ? '-' : '';
    final formatted = exactCents
        ? BnFormatters.takaExact(amount.abs(), isBn: isBn)
        : BnFormatters.taka(amount.abs(), isBn: isBn);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tinted
            ? tokens.surfaceMuted.withValues(alpha: 0.72)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: tokens.textPrimary),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$prefix$formatted',
            style: AppTypography.amount(
              context,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: amountColor ?? tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatementTotalBanner extends StatelessWidget {
  const _StatementTotalBanner({
    required this.label,
    required this.amountText,
    required this.fg,
    required this.bg,
    this.large = false,
  });

  final String label;
  final String amountText;
  final Color fg;
  final Color bg;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: large ? 13 : 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: large ? 15 : 13.5,
                color: fg,
              ),
            ),
          ),
          Text(
            amountText,
            style: AppTypography.amount(
              context,
              fontSize: large ? 19 : 14.5,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeductionGroupRow extends StatelessWidget {
  const _DeductionGroupRow({
    required this.item,
    required this.computedAmount,
    required this.bn,
    required this.lang,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final DeductionItem item;
  final double computedAmount;
  final bool bn;
  final LanguageController lang;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final subtitle = item.valueType == DeductionValueType.fixed
        ? BnFormatters.takaExact(item.value, isBn: bn)
        : '${BnFormatters.number(item.value, isBn: bn)}% (${BnFormatters.takaExact(computedAmount, isBn: bn)})';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Switch(value: item.isActive, onChanged: (_) => onToggle()),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: item.isActive
                        ? tokens.textPrimary
                        : tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.tabular(
                    TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: lang.tr('Edit', 'সম্পাদনা'),
            icon: Icon(Icons.edit_outlined, size: 19, color: tokens.primary),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: lang.tr('Delete', 'মুছুন'),
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: tokens.error,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan,
    required this.bn,
    required this.lang,
    required this.onPayEmi,
    required this.onDelete,
  });

  final LoanItem loan;
  final bool bn;
  final LanguageController lang;
  final VoidCallback onPayEmi;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final progress = loan.totalInstallments > 0
        ? (loan.paidInstallments / loan.totalInstallments).clamp(0.0, 1.0)
        : 0.0;

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: loan.isCompleted
                      ? tokens.successSoft
                      : tokens.softTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  loan.isCompleted
                      ? Icons.check_circle_outline_rounded
                      : Icons.payments_outlined,
                  size: 19,
                  color: loan.isCompleted ? tokens.success : tokens.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loan.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      '${lang.tr('EMI', 'মাসিক কিস্তি')}: ${BnFormatters.taka(loan.monthlyInstallment, isBn: bn)} • '
                      '${lang.tr('Paid', 'পরিশোধ')}: ${BnFormatters.number(loan.paidInstallments, isBn: bn)}/${BnFormatters.number(loan.totalInstallments, isBn: bn)}',
                      style: AppTypography.tabular(
                        TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded, color: tokens.error),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: tokens.surfaceMuted,
              color: loan.isCompleted ? tokens.success : tokens.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lang.tr('Remaining Balance', 'অবশিষ্ট লোন'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                    Text(
                      BnFormatters.taka(loan.remainingAmount, isBn: bn),
                      style: AppTypography.amount(
                        context,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: loan.isCompleted
                            ? tokens.success
                            : tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!loan.isCompleted)
                OutlinedButton(
                  onPressed: onPayEmi,
                  child: Text(lang.tr('Pay 1 EMI', '১ কিস্তি পরিশোধিত')),
                )
              else
                StatusBadge(
                  label: lang.tr('Completed', 'সম্পূর্ণ পরিশোধিত'),
                  tone: AppStatusTone.success,
                  icon: Icons.verified_rounded,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IbasRoadmapCard extends StatelessWidget {
  const _IbasRoadmapCard({
    required this.profile,
    required this.jan2028Slip,
    required this.lang,
    required this.isBn,
    required this.onDownloadPdf,
  });

  final EmployeeProfile profile;
  final MonthlyPayslip jan2028Slip;
  final LanguageController lang;
  final bool isBn;
  final VoidCallback onDownloadPdf;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final hasPre = profile.pre2026Basic != null && profile.pre2026Basic! > 0;
    final ibas = hasPre
        ? BdPayScaleData.calculateIbasFixation(
            payGrade: profile.payGrade,
            basicOn30Jun2026: profile.pre2026Basic!,
          )
        : null;
    final jul2026 =
        ibas?.phase1Jul2026Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2026, 7, 1),
        );
    final jan2027 =
        ibas?.phase2Jan2027Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 1, 1),
        );
    final jul2027Inc =
        ibas?.jul2027WithIncrement ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 7, 1),
        );

    final now = DateTime.now();
    final activeStepIndex = now.isBefore(DateTime(2027, 1, 1))
        ? 0
        : now.isBefore(DateTime(2027, 7, 1))
        ? 1
        : now.isBefore(DateTime(2028, 1, 1))
        ? (ibas != null ? 3 : 2)
        : -1;

    final steps = <({String title, String subtitle, double amount})>[
      (
        title: lang.tr('01 Jul 2026 (Phase 1)', '০১ জুলাই ২০২৬ (ধাপ ১)'),
        subtitle: lang.tr('50% initial scale jump', 'প্রাথমিক ৫০% বেতন ধাপ'),
        amount: jul2026,
      ),
      (
        title: lang.tr('01 Jan 2027 (Phase 2)', '০১ জানু ২০২৭ (ধাপ ২)'),
        subtitle: lang.tr(
          '75% transitional fixation',
          '৭৫% মধ্যবর্তী ফিক্সেশন',
        ),
        amount: jan2027,
      ),
      if (ibas != null)
        (
          title: lang.tr('01 Jul 2027 Base (100%)', '০১ জুলাই ২০২৭ মূল (১০০%)'),
          subtitle: lang.tr('Full 9th pay scale base', 'পূর্ণ ১০০% মূল স্কেল'),
          amount: ibas.phase3Jul2027Base,
        ),
      (
        title: lang.tr(
          '01 Jul 2027 + Annual Inc',
          '০১ জুলাই ২০২৭ + ইনক্রিমেন্ট',
        ),
        subtitle: lang.tr(
          'Annual increment progression',
          'বার্ষিক বেতন বৃদ্ধি যুক্ত',
        ),
        amount: jul2027Inc,
      ),
    ];

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: lang.tr(
              '9th Pay Scale Roadmap (2026–2028 iBAS++)',
              '৯ম পে-স্কেল রোডম্যাপ (২০২৬–২০২৮ iBAS++)',
            ),
            icon: Icons.timeline_rounded,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++)
            _TimelineStepRow(
              title: steps[i].title,
              subtitle: steps[i].subtitle,
              amountText: BnFormatters.taka(steps[i].amount, isBn: isBn),
              isCurrent: i == activeStepIndex,
              isCompleted: activeStepIndex == -1 || i < activeStepIndex,
              isLast: i == steps.length - 1,
              activeBadgeText: lang.tr('Active', 'চলমান'),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.softTint,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.primary.withValues(alpha: 0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 17,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lang.tr(
                          'Jan 2028 Full Salary (${profile.postingArea.label(false)})',
                          'জানুয়ারি ২০২৮ পূর্ণাঙ্গ বেতন (${profile.postingArea.label(true)})',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tokens.deep,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MilestoneAmountRow(
                  label: lang.tr('Basic Pay', 'মূল বেতন'),
                  value: BnFormatters.taka(jan2028Slip.basicSalary, isBn: isBn),
                ),
                _MilestoneAmountRow(
                  label:
                      '${lang.tr('House Rent', 'বাড়িভাড়া')} (${BnFormatters.number(jan2028Slip.houseRentPercent, isBn: isBn)}%)',
                  value: BnFormatters.taka(
                    jan2028Slip.houseRentAllowance,
                    isBn: isBn,
                  ),
                ),
                _MilestoneAmountRow(
                  label: lang.tr('Medical Allowance', 'চিকিৎসা ভাতা'),
                  value: BnFormatters.taka(
                    jan2028Slip.medicalAllowance,
                    isBn: isBn,
                  ),
                ),
                if (jan2028Slip.mobileAllowance > 0)
                  _MilestoneAmountRow(
                    label: lang.tr('Mobile Allowance', 'মোবাইল ভাতা'),
                    value: BnFormatters.taka(
                      jan2028Slip.mobileAllowance,
                      isBn: isBn,
                    ),
                  ),
                if (jan2028Slip.educationAllowance > 0)
                  _MilestoneAmountRow(
                    label: lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা'),
                    value: BnFormatters.taka(
                      jan2028Slip.educationAllowance,
                      isBn: isBn,
                    ),
                  ),
                if (jan2028Slip.tiffinAllowance > 0)
                  _MilestoneAmountRow(
                    label: lang.tr('Tiffin Allowance', 'টিফিন ভাতা'),
                    value: BnFormatters.taka(
                      jan2028Slip.tiffinAllowance,
                      isBn: isBn,
                    ),
                  ),
                Divider(
                  height: 16,
                  color: tokens.primary.withValues(alpha: 0.2),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        lang.tr(
                          'Total Gross (Jan 2028)',
                          'সর্বমোট বেতন (জানু ২০২৮)',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      BnFormatters.taka(jan2028Slip.grossSalary, isBn: isBn),
                      style: AppTypography.amount(
                        context,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onDownloadPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                lang.tr(
                  'Download iBAS++ Fixation Sheet (PDF)',
                  'iBAS++ ফিক্সেশন শিট (PDF) ডাউনলোড',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.isCurrent,
    required this.isCompleted,
    required this.isLast,
    required this.activeBadgeText,
  });

  final String title;
  final String subtitle;
  final String amountText;
  final bool isCurrent;
  final bool isCompleted;
  final bool isLast;
  final String activeBadgeText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dotColor = isCurrent
        ? tokens.primary
        : isCompleted
        ? tokens.success
        : tokens.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: isCurrent || isCompleted ? dotColor : tokens.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCurrent
                          ? tokens.softTint
                          : isCompleted
                          ? dotColor
                          : tokens.textSecondary,
                      width: isCurrent ? 3 : 1.8,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: isCompleted ? tokens.success : tokens.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isCurrent ? tokens.softTint : tokens.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isCurrent
                      ? tokens.primary.withValues(alpha: 0.35)
                      : tokens.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isCurrent
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isCurrent
                                      ? tokens.deep
                                      : tokens.textPrimary,
                                ),
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 6),
                              StatusBadge(
                                label: activeBadgeText,
                                tone: AppStatusTone.primary,
                                compact: true,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    amountText,
                    style: AppTypography.amount(
                      context,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isCurrent ? tokens.primary : tokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneAmountRow extends StatelessWidget {
  const _MilestoneAmountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            ),
          ),
          Text(
            value,
            style: AppTypography.amount(
              context,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
