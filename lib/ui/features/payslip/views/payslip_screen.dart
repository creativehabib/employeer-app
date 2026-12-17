import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/deduction_item.dart';
import 'package:employeer_app/domain/models/loan_item.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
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

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(msg),
        ),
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
      ..writeln('${lang.tr('Organization', 'প্রতিষ্ঠান')}: ${p.organizationName}')
      ..writeln('------------------------------------')
      ..writeln('${lang.tr('Basic Salary', 'মূল বেতন')}: ${BnFormatters.taka(slip.basicSalary, isBn: bn)}')
      ..writeln('${lang.tr('House Rent', 'বাড়িভাড়া ভাতা')} (${BnFormatters.number(slip.houseRentPercent, isBn: bn)}%): ${BnFormatters.taka(slip.houseRentAllowance, isBn: bn)}')
      ..writeln('${lang.tr('Medical', 'চিকিৎসা ভাতা')}: ${BnFormatters.taka(slip.medicalAllowance, isBn: bn)}')
      ..writeln('${lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা')}: ${BnFormatters.taka(slip.educationAllowance, isBn: bn)}')
      ..writeln('${lang.tr('Special Benefit', 'বিশেষ সুবিধা')}: ${BnFormatters.taka(slip.specialBenefitAllowance, isBn: bn)}')
      ..writeln('${lang.tr('Other', 'অন্যান্য ভাতা')}: ${BnFormatters.taka(slip.otherAllowance + slip.tiffinAllowance, isBn: bn)}')
      ..writeln('${lang.tr('Gross Salary', 'মোট বেতন')}: ${BnFormatters.taka(slip.grossSalary, isBn: bn)}')
      ..writeln('------------------------------------')
      ..writeln(lang.tr('Deductions & Loans:', 'কর্তন ও লোন:'));

    for (final d in slip.deductionLines) {
      buffer.writeln('- ${d.label}: ${BnFormatters.taka(d.amount, isBn: bn)}');
    }
    for (final l in slip.loanLines) {
      buffer.writeln('- ${l.label} (${l.note ?? ''}): ${BnFormatters.taka(l.amount, isBn: bn)}');
    }
    buffer
      ..writeln('${lang.tr('Total Deductions', 'মোট কর্তন')}: ${BnFormatters.taka(slip.totalDeductions, isBn: bn)}')
      ..writeln('${lang.tr('Net Payable', 'হাতে পাওয়া নিট বেতন')}: ${BnFormatters.taka(slip.netSalary, isBn: bn)}');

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
        lang.tr(
          'Failed to generate PDF: $e',
          'পিডিএফ তৈরি করা যায়নি: $e',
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
                  labelText: lang.tr('Category (e.g. GPF, Tax)', 'খাতের নাম (যেমন: GPF, আয়কর)'),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DeductionValueType>(
                initialValue: valueType,
                decoration: InputDecoration(
                  labelText: lang.tr('Calculation Type', 'হিসাবের ধরন'),
                ),
                items: DeductionValueType.values
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(t.label(bn)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => valueType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valueCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: valueType == DeductionValueType.fixed
                      ? lang.tr('Amount (৳)', 'পরিমাণ (৳)')
                      : lang.tr('Percentage of Basic (%)', 'মূল বেতনের শতকরা (%)'),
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
                    id: existing?.id ?? 'ded_${DateTime.now().millisecondsSinceEpoch}',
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
        title: Text(lang.tr('Add Institutional Loan', 'নতুন প্রাতিষ্ঠানিক লোন যোগ')),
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
                decoration: InputDecoration(
                  labelText: lang.tr('Total Loan Amount (৳)', 'মোট লোন (৳)'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emiCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: lang.tr('Monthly Installment / EMI (৳)', 'মাসিক কিস্তি / EMI (৳)'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: totalInstCtrl,
                      keyboardType: TextInputType.number,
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
        final slip = vm.payslip(forNextMonth: _showNextMonth, isBn: bn);
        final inc = vm.nextIncrement;
        final primary = Theme.of(context).colorScheme.primary;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(lang.tr('Current Month', 'চলতি মাসের পে-স্লিপ')),
                  icon: const Icon(Icons.receipt_long_rounded),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(lang.tr('Next Month Forecast', 'পরবর্তী মাসের প্রজেকশন')),
                  icon: const Icon(Icons.upcoming_rounded),
                ),
              ],
              selected: {_showNextMonth},
              onSelectionChanged: (s) =>
                  setState(() => _showNextMonth = s.first),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr('Monthly Payslip', 'মাসিক পে-স্লিপ'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${BnFormatters.monthYear(slip.monthDate, isBn: bn)} • ${vm.profile.organizationName}',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: lang.tr('Download PDF', 'পিডিএফ ডাউনলোড'),
                          onPressed: () => _downloadPdf(slip),
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: lang.tr('Copy Payslip', 'পে-স্লিপ কপি'),
                          onPressed: () => _copyPayslip(slip),
                          icon: const Icon(Icons.copy_rounded),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _line(
                      '${lang.tr('Basic Salary', 'মূল বেতন')} (${inc.gradeTitle(bn)})',
                      slip.basicSalary,
                      isBn: bn,
                    ),
                    _line(
                      '${lang.tr('House Rent', 'বাড়িভাড়া ভাতা')} (${BnFormatters.number(slip.houseRentPercent, isBn: bn)}%)',
                      slip.houseRentAllowance,
                      isBn: bn,
                    ),
                    _line(
                      lang.tr('Medical Allowance', 'চিকিৎসা ভাতা'),
                      slip.medicalAllowance,
                      isBn: bn,
                    ),
                    if (slip.educationAllowance > 0)
                      _line(
                        lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা'),
                        slip.educationAllowance,
                        isBn: bn,
                      ),
                    if (slip.tiffinAllowance > 0)
                      _line(
                        lang.tr('Tiffin Allowance', 'টিফিন ভাতা'),
                        slip.tiffinAllowance,
                        isBn: bn,
                      ),
                    if (slip.mobileAllowance > 0)
                      _line(
                        lang.tr('Mobile Allowance', 'মোবাইল ভাতা'),
                        slip.mobileAllowance,
                        isBn: bn,
                      ),
                    if (slip.specialBenefitAllowance > 0)
                      _line(
                        lang.tr('Special Benefit (2025-26)', 'বিশেষ সুবিধা ভাতা'),
                        slip.specialBenefitAllowance,
                        isBn: bn,
                      ),
                    if (slip.otherAllowance > 0)
                      _line(
                        lang.tr('Other Allowance', 'অন্যান্য ভাতা'),
                        slip.otherAllowance,
                        isBn: bn,
                      ),
                    const Divider(),
                    _line(
                      lang.tr('Gross Salary', 'মোট বেতন (Gross)'),
                      slip.grossSalary,
                      isBn: bn,
                      isBold: true,
                      color: primary,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      lang.tr('Deductions & Loan EMIs', 'কর্তন ও লোন ডিডাকশন'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.dangerRed,
                          ),
                    ),
                    const SizedBox(height: 6),
                    if (slip.deductionLines.isEmpty && slip.loanLines.isEmpty)
                      Text(
                        lang.tr(
                          'No active deductions or loans.',
                          'কোনো সক্রিয় কর্তন বা লোন নেই।',
                        ),
                      ),
                    for (final d in slip.deductionLines)
                      _line(
                        d.note == null ? d.label : '${d.label} (${d.note})',
                        -d.amount,
                        isBn: bn,
                        color: Colors.red.shade600,
                        exactCents: true,
                      ),
                    for (final l in slip.loanLines)
                      _line(
                        '${l.label} (${l.note ?? ''})',
                        -l.amount,
                        isBn: bn,
                        color: Colors.deepOrange.shade600,
                      ),
                    const Divider(),
                    _line(
                      lang.tr('Total Deductions', 'মোট কর্তন'),
                      slip.totalDeductions,
                      isBn: bn,
                      isBold: true,
                      color: AppTheme.dangerRed,
                      exactCents: true,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            lang.tr('Net Payable Salary', 'হাতে পাওয়া নিট বেতন'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            BnFormatters.taka(slip.netSalary, isBn: bn),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.tr('Organization Deductions', 'প্রতিষ্ঠানভিত্তিক কর্তনের খাত'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => _showDeductionDialog(),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: Text(lang.tr('Add', 'যোগ করুন')),
                ),
              ],
            ),
            for (final d in vm.deductions)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Switch(
                    value: d.isActive,
                    onChanged: (_) async {
                      await vm.toggleDeduction(d.id);
                      _toast(
                        lang.tr(
                          '${d.title} updated',
                          '${d.title} আপডেট করা হয়েছে',
                        ),
                      );
                    },
                  ),
                  title: Text(d.title),
                  subtitle: Text(
                    d.valueType == DeductionValueType.fixed
                        ? BnFormatters.takaExact(d.value, isBn: bn)
                        : '${BnFormatters.number(d.value, isBn: bn)}% (${BnFormatters.takaExact(d.computeAmount(slip.basicSalary), isBn: bn)})',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: lang.tr('Edit', 'সম্পাদনা'),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showDeductionDialog(existing: d),
                      ),
                      IconButton(
                        tooltip: lang.tr('Delete', 'মুছুন'),
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await vm.deleteDeduction(d.id);
                          _toast(lang.tr('Deduction removed', 'কর্তন মুছে ফেলা হয়েছে'));
                        },
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.tr('Loans & EMI Management', 'লোন ও কিস্তি (EMI) ম্যানেজমেন্ট'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _showAddLoanDialog,
                  icon: const Icon(Icons.add_card_rounded),
                  label: Text(lang.tr('Add Loan', 'লোন যোগ')),
                ),
              ],
            ),
            if (vm.loans.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    lang.tr('No loans added yet.', 'কোনো লোন যুক্ত করা হয়নি।'),
                  ),
                ),
              ),
            for (final loan in vm.loans)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            loan.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await vm.deleteLoan(loan.id);
                              _toast(lang.tr('Loan removed', 'লোন মুছে ফেলা হয়েছে'));
                            },
                          ),
                        ],
                      ),
                      Text(
                        '${lang.tr('EMI', 'মাসিক কিস্তি')}: ${BnFormatters.taka(loan.monthlyInstallment, isBn: bn)} • '
                        '${lang.tr('Paid', 'পরিশোধ')}: ${BnFormatters.number(loan.paidInstallments, isBn: bn)}/${BnFormatters.number(loan.totalInstallments, isBn: bn)}',
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: loan.totalInstallments > 0
                            ? loan.paidInstallments / loan.totalInstallments
                            : 0,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${lang.tr('Remaining', 'বাকি')}: ${BnFormatters.taka(loan.remainingAmount, isBn: bn)}',
                          ),
                          if (!loan.isCompleted)
                            OutlinedButton(
                              onPressed: () async {
                                await vm.markLoanInstallmentPaid(loan.id);
                                _toast(
                                  lang.tr(
                                    '1 EMI marked paid',
                                    '১টি কিস্তি পরিশোধিত হয়েছে',
                                  ),
                                );
                              },
                              child: Text(
                                lang.tr('Pay 1 EMI', '১ কিস্তি পরিশোধিত'),
                              ),
                            )
                          else
                            Chip(
                              label: Text(
                                lang.tr('Completed', 'সম্পূর্ণ পরিশোধিত'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _line(
    String label,
    double amount, {
    required bool isBn,
    bool isBold = false,
    Color? color,
    bool exactCents = false,
  }) {
    final prefix = amount < 0 ? '-' : '';
    final formatted = exactCents
        ? BnFormatters.takaExact(amount.abs(), isBn: isBn)
        : BnFormatters.taka(amount.abs(), isBn: isBn);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '$prefix$formatted',
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
