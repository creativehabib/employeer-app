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
      ..writeln('${lang.tr('Mobile Allowance', 'মোবাইল ভাতা')}: ${BnFormatters.taka(slip.mobileAllowance, isBn: bn)}')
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
            if (vm.profile.organizationType != OrganizationType.private &&
                vm.profile.payGrade > 0) ...[
              const SizedBox(height: 16),
              _IbasRoadmapCard(
                profile: vm.profile,
                jan2028Slip: vm.jan2028Payslip(isBn: bn),
                lang: lang,
                isBn: bn,
                primary: primary,
                onDownloadPdf: _downloadIbasFixationPdf,
              ),
            ],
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

class _IbasRoadmapCard extends StatelessWidget {
  const _IbasRoadmapCard({
    required this.profile,
    required this.jan2028Slip,
    required this.lang,
    required this.isBn,
    required this.primary,
    required this.onDownloadPdf,
  });

  final EmployeeProfile profile;
  final MonthlyPayslip jan2028Slip;
  final LanguageController lang;
  final bool isBn;
  final Color primary;
  final VoidCallback onDownloadPdf;

  @override
  Widget build(BuildContext context) {
    final hasPre = profile.pre2026Basic != null && profile.pre2026Basic! > 0;
    final ibas = hasPre
        ? BdPayScaleData.calculateIbasFixation(
            payGrade: profile.payGrade,
            basicOn30Jun2026: profile.pre2026Basic!,
          )
        : null;
    final jul2026 = ibas?.phase1Jul2026Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2026, 7, 1),
        );
    final jan2027 = ibas?.phase2Jan2027Payable ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 1, 1),
        );
    final jul2027Inc = ibas?.jul2027WithIncrement ??
        ServiceCalculator.effectiveBasicSalary(
          profile,
          now: DateTime(2027, 7, 1),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.timeline_rounded, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    lang.tr(
                      '9th Pay Scale Roadmap (2026–2028 iBAS++)',
                      '৯ম পে-স্কেল রোডম্যাপ (২০২৬–২০২৮ iBAS++)',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _milestoneRow(
              lang.tr('01 Jul 2026 (Phase 1)', '০১ জুলাই ২০২৬ (ধাপ ১)'),
              BnFormatters.taka(jul2026, isBn: isBn),
            ),
            _milestoneRow(
              lang.tr('01 Jan 2027 (Phase 2)', '০১ জানু ২০২৭ (ধাপ ২)'),
              BnFormatters.taka(jan2027, isBn: isBn),
            ),
            if (ibas != null)
              _milestoneRow(
                lang.tr('01 Jul 2027 Base (100%)', '০১ জুলাই ২০২৭ মূল (১০০%)'),
                BnFormatters.taka(ibas.phase3Jul2027Base, isBn: isBn),
              ),
            _milestoneRow(
              lang.tr('01 Jul 2027 + Annual Inc', '০১ জুলাই ২০২৭ + ইনক্রিমেন্ট'),
              BnFormatters.taka(jul2027Inc, isBn: isBn),
              isHighlighted: true,
            ),
            const Divider(height: 18),
            Text(
              lang.tr(
                'Jan 2028 Full Salary (${profile.postingArea.label(false)})',
                'জানুয়ারি ২০২৮ পূর্ণাঙ্গ বেতন (${profile.postingArea.label(true)})',
              ),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: primary,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 6),
            _milestoneRow(
              lang.tr('Basic Pay', 'মূল বেতন'),
              BnFormatters.taka(jan2028Slip.basicSalary, isBn: isBn),
            ),
            _milestoneRow(
              '${lang.tr('House Rent', 'বাড়িভাড়া')} (${BnFormatters.number(jan2028Slip.houseRentPercent, isBn: isBn)}%)',
              BnFormatters.taka(jan2028Slip.houseRentAllowance, isBn: isBn),
            ),
            _milestoneRow(
              lang.tr('Medical Allowance', 'চিকিৎসা ভাতা'),
              BnFormatters.taka(jan2028Slip.medicalAllowance, isBn: isBn),
            ),
            if (jan2028Slip.mobileAllowance > 0)
              _milestoneRow(
                lang.tr('Mobile Allowance', 'মোবাইল ভাতা'),
                BnFormatters.taka(jan2028Slip.mobileAllowance, isBn: isBn),
              ),
            if (jan2028Slip.educationAllowance > 0)
              _milestoneRow(
                lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা'),
                BnFormatters.taka(jan2028Slip.educationAllowance, isBn: isBn),
              ),
            if (jan2028Slip.tiffinAllowance > 0)
              _milestoneRow(
                lang.tr('Tiffin Allowance', 'টিফিন ভাতা'),
                BnFormatters.taka(jan2028Slip.tiffinAllowance, isBn: isBn),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.tr('Total Gross (Jan 2028)', 'সর্বমোট বেতন (জানু ২০২৮)'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  BnFormatters.taka(jan2028Slip.grossSalary, isBn: isBn),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: primary,
                  ),
                ),
              ],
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
      ),
    );
  }

  Widget _milestoneRow(
    String label,
    String value, {
    bool isHighlighted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isHighlighted ? primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
