import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/deduction_item.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/models/reminder_item.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/community/views/community_screen.dart';
import 'package:employeer_app/ui/features/tools/views/employee_extra_tools.dart';
import 'package:employeer_app/ui/features/tools/widgets/prayer_times_sheet.dart';

/// Opens the Bangladesh 20-Grade Pay Scale (2015 & 9th Scale 2026) reference sheet.
void openPayScaleExplorerSheet({
  required BuildContext context,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      builder: (context, scrollCtrl) => ListView.builder(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(16),
        itemCount: BdPayScaleData.grades.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.tr(
                      'Bangladesh Pay Scale (2015 & 9th Scale 2026)',
                      'বাংলাদেশ পে-স্কেল (২০১৫ ও ৯ম পে-স্কেল ২০২৬)',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lang.tr(
                      '2026 Phased Basic: Jul 2026 (40%/50%) → Jan 2027 (70%/75%) → Jul 2027 (100%) • Full Allowances: Jan 2028',
                      '২০২৬ বাস্তবায়ন: ১ জুলাই ২০২৬ (৪০%/৫০%) → ১ জানু ২০২৭ (৭০%/৭৫%) → ১ জুলাই ২০২৭ (১০০%) • পূর্ণ ভাতা: ১ জানু ২০২৮',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }
          final g = BdPayScaleData.grades[index - 1];
          final scale26 = BdPayScaleData.payScale2026[g.grade];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                g.title(bn),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '2015: ${BnFormatters.taka(g.startBasic, isBn: bn)} - ${BnFormatters.taka(g.maxBasic, isBn: bn)}\n'
                '2026 (9th): ${BnFormatters.taka(scale26?.start ?? g.startBasic, isBn: bn)} - ${BnFormatters.taka(scale26?.max ?? g.maxBasic, isBn: bn)}',
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    ),
  );
}

/// Opens the Pension, Gratuity & GPF Corpus estimator sheet.
void openPensionEstimatorSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  final p = viewModel.profile;
  final ret = ServiceCalculator.calculateRetirement(p);
  final projectedFinalBasic = ServiceCalculator.effectiveBasicSalary(
    p,
    now: ret.finalRetirementDate,
  );
  final projectedYears = ServiceCalculator.diffBetween(
    p.joiningDate,
    ret.finalRetirementDate,
  ).years;
  final yearsRemaining = (ret.finalRetirementDate.year - DateTime.now().year)
      .clamp(0, 40);

  final basicCtrl = TextEditingController(
    text: projectedFinalBasic.toStringAsFixed(0),
  );
  final yearsCtrl = TextEditingController(
    text: projectedYears.clamp(5, 25).toString(),
  );
  final gpfBalanceCtrl = TextEditingController(text: '0');
  final gpfRateCtrl = TextEditingController(text: '10');

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setModalState) {
        final basic = double.tryParse(basicCtrl.text) ?? projectedFinalBasic;
        final years = int.tryParse(yearsCtrl.text) ?? 25;
        final existingGpf = double.tryParse(gpfBalanceCtrl.text) ?? 0;
        final gpfPct = double.tryParse(gpfRateCtrl.text) ?? 10;
        final res = ServiceCalculator.estimatePension(
          finalBasic: basic,
          serviceYears: years,
        );
        final gpfRes = ServiceCalculator.projectGpfFund(
          monthlyBasic: p.basicSalary,
          yearsRemaining: yearsRemaining,
          gpfPercent: gpfPct,
          currentBalance: existingGpf,
        );
        final primary = Theme.of(context).colorScheme.primary;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.tr(
                    'Pension, Gratuity & GPF Corpus',
                    'পেনশন, গ্র্যাচুইটি ও জিপিএফ কর্পাস',
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: basicCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Projected Final Basic Salary (৳)',
                      'অবসরকালীন সম্ভাব্য মূল বেতন (৳)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: yearsCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Service Years (5-25 yrs)',
                      'মোট চাকরিকাল (৫-২৫ বছর)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: gpfBalanceCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Current GPF Balance (৳)',
                            'বর্তমান জিপিএফ স্থিতি (৳)',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: gpfRateCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr('GPF %', 'জিপিএফ %'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  color: primary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Gratuity Lump Sum:',
                                'এককালীন আনুতোষিক:',
                              ),
                            ),
                            Text(
                              BnFormatters.taka(res.gratuityLumpSum, isBn: bn),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Monthly Pension:',
                                'সম্ভাব্য মাসিক পেনশন:',
                              ),
                            ),
                            Text(
                              BnFormatters.taka(res.monthlyPension, isBn: bn),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${lang.tr('Projected GPF Corpus', 'অবসরে সম্ভাব্য জিপিএফ তহবিল')} (${BnFormatters.number(yearsRemaining, isBn: bn)} ${lang.tr('yrs @13%', 'বছর @১৩%')})',
                              ),
                            ),
                            Text(
                              BnFormatters.taka(
                                gpfRes.closingBalance,
                                isBn: bn,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15.5,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Opens the Bangladesh Income Tax (TDS) & GPF / Salary Estimator sheet.
void openTaxAndGpfSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final bn = lang.isBn;
  final profile = viewModel.profile;
  final slip = viewModel.currentMonthPayslip;
  final basicCtrl = TextEditingController(
    text: slip.basicSalary.toStringAsFixed(0),
  );
  final grossCtrl = TextEditingController(
    text: slip.grossSalary.toStringAsFixed(0),
  );
  final gpfCtrl = TextEditingController(text: '10');
  double taxFreeThreshold = 375000;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setModalState) {
        final basic = double.tryParse(basicCtrl.text) ?? slip.basicSalary;
        final gross = double.tryParse(grossCtrl.text) ?? slip.grossSalary;
        final gpfPct = double.tryParse(gpfCtrl.text) ?? 10;
        final res = ServiceCalculator.calculateBangladeshIncomeTax(
          monthlyBasic: basic,
          monthlyGross: gross,
          organizationType: profile.organizationType,
          gpfPercent: gpfPct,
          taxFreeThreshold: taxFreeThreshold,
        );
        final primary = Theme.of(context).colorScheme.primary;
        final isGovt = profile.organizationType != OrganizationType.private;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.tr(
                    'Bangladesh Income Tax & GPF Estimator',
                    'বাংলাদেশ আয়কর (TDS) ও জিপিএফ এস্টিমেটর',
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isGovt
                      ? lang.tr(
                          'Govt rule: 12× Basic + 2× Bonus + 20% Boishakhi are taxable (HRA/Medical/Edu exempt). Exceeding threshold triggers 10%+ slab & ৳5,000/yr minimum tax.',
                          'সরকারি নিয়ম: ১২ মাসের বেসিক + ২ উৎসব বোনাস + ২০% বৈশাখী ভাতা করযোগ্য (বাড়িভাড়া/চিকিৎসা করমুক্ত)। সীমা ছাড়ালে ১০%+ স্ল্যাব ও ন্যূনতম ৳৫,০০০/বছর কর প্রযোজ্য।',
                        )
                      : lang.tr(
                          'Private rule: 1/3rd of annual income (up to ৳5,00,000) is exempt; excess taxed at 10%+ progressive slabs.',
                          'বেসরকারি নিয়ম: বাৎসরিক আয়ের ১/৩ অংশ (সর্বোচ্চ ৳৫,০০,০০০) করমুক্ত; অবশিষ্ট আয়ে ১০%+ স্ল্যাব কর প্রযোজ্য।',
                        ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<double>(
                  initialValue: taxFreeThreshold,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Tax-Free Income Limit',
                      'করমুক্ত আয়সীমা',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 350000,
                      child: Text(
                        lang.tr(
                          '৳3,50,000 (FY 2025-26 General)',
                          '৳৩,৫০,০০০ (২০২৫-২৬ অর্থবছর)',
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 375000,
                      child: Text(
                        lang.tr(
                          '৳3,75,000 (৳26k+ Basic Threshold)',
                          '৳৩,৭৫,০০০ (৳২৬,০০০+ বেসিক সীমা)',
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 400000,
                      child: Text(
                        lang.tr(
                          '৳4,00,000 (AY 2026-27 General)',
                          '৳৪,০০,০০০ (২০২৬-২৭ করবর্ষ সাধারণ)',
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 450000,
                      child: Text(
                        lang.tr(
                          '৳4,50,000 (Women / 65+ Citizen)',
                          '৳৪,৫০,০০০ (নারী / ৬৫+ প্রবীণ)',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => taxFreeThreshold = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: basicCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Monthly Basic (৳)',
                      'মাসিক মূল বেতন (৳)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: grossCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Monthly Gross (৳)',
                            'মাসিক মোট বেতন (৳)',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: gpfCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'GPF / PF (%)',
                            'জিপিএফ / পিএফ (%)',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  color: primary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Annual Taxable Income:',
                                'বাৎসরিক করযোগ্য আয়:',
                              ),
                            ),
                            Text(
                              BnFormatters.taka(
                                res.annualTaxableIncome,
                                isBn: bn,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Annual GPF/PF Savings:',
                                'বাৎসরিক জিপিএফ সঞ্চয়:',
                              ),
                            ),
                            Text(
                              BnFormatters.taka(res.annualGpf, isBn: bn),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              res.minimumTaxApplied
                                  ? lang.tr(
                                      'Estimated Annual Tax (Min Tax):',
                                      'বাৎসরিক আয়কর (ন্যূনতম কর):',
                                    )
                                  : lang.tr(
                                      'Estimated Annual Tax:',
                                      'সম্ভাব্য বাৎসরিক আয়কর:',
                                    ),
                            ),
                            Text(
                              BnFormatters.taka(res.annualTax, isBn: bn),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.dangerRed,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Monthly Source Tax (TDS):',
                                'মাসিক আয়কর কর্তন (TDS):',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${BnFormatters.taka(res.monthlyTax, isBn: bn)} (${res.effectivePercentOfBasic.toStringAsFixed(2)}%)',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppTheme.dangerRed,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.playlist_add_check_rounded),
                    label: Text(
                      lang.tr(
                        'Apply Monthly Tax to Payslip Deductions',
                        'মাসিক আয়কর পে-স্লিপ কর্তনে যোগ/আপডেট করুন',
                      ),
                    ),
                    onPressed: res.monthlyTax <= 0
                        ? null
                        : () async {
                            await viewModel.addOrUpdateDeduction(
                              DeductionItem(
                                id: 'ded_income_tax_tds',
                                title: lang.tr(
                                  'Income Tax (TDS)',
                                  'আয়কর কর্তন (TDS)',
                                ),
                                value: res.monthlyTax,
                                valueType: DeductionValueType.fixed,
                                isActive: true,
                              ),
                            );
                            if (!sheetContext.mounted) return;
                            Navigator.pop(sheetContext);
                            messenger.showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  lang.tr(
                                    'Monthly Income Tax deduction updated (${BnFormatters.taka(res.monthlyTax, isBn: false)})',
                                    'মাসিক আয়কর কর্তন আপডেট হয়েছে (${BnFormatters.taka(res.monthlyTax, isBn: true)})',
                                  ),
                                ),
                              ),
                            );
                          },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddReminderDialog() async {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var dueDate = DateTime.now().add(const Duration(days: 7));

    final item = await showDialog<ReminderItem>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(lang.tr('Add Reminder', 'নতুন রিমাইন্ডার যোগ')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: lang.tr('Title', 'শিরোনাম'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: InputDecoration(
                  labelText: lang.tr('Description', 'বিবরণ'),
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(lang.tr('Date', 'তারিখ')),
                subtitle: Text(BnFormatters.date(dueDate, isBn: bn)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: dueDate,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 30),
                    ),
                    lastDate: DateTime(2045),
                  );
                  if (picked != null) {
                    setModalState(() => dueDate = picked);
                  }
                },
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
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(
                  context,
                  ReminderItem(
                    id: 'rem_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    dueDate: dueDate,
                    category: ReminderCategory.custom,
                  ),
                );
              },
              child: Text(lang.tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );

    if (item != null) {
      await widget.viewModel.addCustomReminder(item);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(lang.tr('Reminder added', 'রিমাইন্ডার যোগ হয়েছে')),
          ),
        );
      }
    }
  }

  void _openPayScaleExplorer() => openPayScaleExplorerSheet(
    context: context,
    lang: widget.languageController,
  );

  void _openPensionEstimator() => openPensionEstimatorSheet(
    context: context,
    viewModel: widget.viewModel,
    lang: widget.languageController,
  );

  void _openDurationCalculator() {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final profile = widget.viewModel.profile;
    var isAgeMode = true;
    var fromDate = profile.dateOfBirth;
    var toDate = DateTime.now();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final diff = ServiceCalculator.diffBetween(fromDate, toDate);
          final primary = Theme.of(context).colorScheme.primary;
          final totalMonths = (diff.years * 12) + diff.months;
          final totalWeeks = diff.totalDays ~/ 7;

          final refToday = DateTime(toDate.year, toDate.month, toDate.day);
          var nextBirthday = DateTime(
            refToday.year,
            fromDate.month,
            fromDate.day,
          );
          if (!nextBirthday.isAfter(refToday)) {
            nextBirthday = DateTime(
              refToday.year + 1,
              fromDate.month,
              fromDate.day,
            );
          }
          final daysToBirthday = nextBirthday.difference(refToday).inDays;

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    lang.tr(
                      'Age & Service Duration Calculator',
                      'বয়স ও চাকরিকাল ক্যালকুলেটর',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(
                          lang.tr('Age Calculator', 'বয়স হিসাব'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: const Icon(Icons.cake_outlined, size: 17),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(
                          lang.tr('Date / Service', 'চাকরিকাল'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        icon: const Icon(Icons.work_outline_rounded, size: 17),
                      ),
                    ],
                    selected: {isAgeMode},
                    onSelectionChanged: (s) => setModalState(() {
                      isAgeMode = s.first;
                      fromDate = isAgeMode
                          ? profile.dateOfBirth
                          : profile.joiningDate;
                    }),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAgeMode
                          ? lang.tr(
                              'Date of Birth (Any Person)',
                              'জন্মতারিখ (যেকোনো ব্যক্তি)',
                            )
                          : lang.tr('Start Date', 'শুরুর তারিখ'),
                    ),
                    subtitle: Text(BnFormatters.date(fromDate, isBn: bn)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: fromDate,
                        firstDate: DateTime(1930),
                        lastDate: DateTime(2050),
                      );
                      if (picked != null) {
                        setModalState(() => fromDate = picked);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAgeMode
                          ? lang.tr(
                              'Calculate As Of Date',
                              'যে তারিখ পর্যন্ত হিসাব',
                            )
                          : lang.tr('End Date', 'শেষ তারিখ'),
                    ),
                    subtitle: Text(BnFormatters.date(toDate, isBn: bn)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: toDate,
                        firstDate: DateTime(1930),
                        lastDate: DateTime(2065),
                      );
                      if (picked != null) setModalState(() => toDate = picked);
                    },
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          BnFormatters.duration(diff, isBn: bn),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: primary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${BnFormatters.number(totalMonths, isBn: bn)} ${lang.tr('months', 'মাস')} • '
                          '${BnFormatters.number(totalWeeks, isBn: bn)} ${lang.tr('weeks', 'সপ্তাহ')} • '
                          '${BnFormatters.number(diff.totalDays, isBn: bn)} ${lang.tr('days', 'দিন')}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (isAgeMode) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${lang.tr('Next Birthday in', 'পরবর্তী জন্মদিন')}: ${BnFormatters.number(daysToBirthday, isBn: bn)} ${lang.tr('days', 'দিন বাকি')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.accentGold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openTaxAndGpfEstimator() => openTaxAndGpfSheet(
    context: context,
    viewModel: widget.viewModel,
    lang: widget.languageController,
  );

  void _openLeaveApplicationGenerator() {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final p = widget.viewModel.profile;
    var selectedType = LeaveType.casual;
    final daysCtrl = TextEditingController(text: '3');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final daysRaw = daysCtrl.text.trim().isEmpty
              ? '3'
              : daysCtrl.text.trim();
          final daysBn = BnFormatters.toBanglaDigits(daysRaw);
          final draft = bn
              ? '''বরাবর,
প্রধান কর্মকর্তা / কর্তৃপক্ষ
${p.organizationName}

বিষয়: ${selectedType.labelBn} মঞ্জুরের আবেদন।

মহোদয়,
যথাবিহীত সম্মানপূর্বক নিবেদন এই যে, আমি ${p.fullName}, পদবি: ${p.designation}। ব্যক্তিগত/পারিবারিক জরুরি প্রয়োজনে আগামী ... তারিখ থেকে মোট $daysBn দিনের ${selectedType.labelBn} প্রয়োজন।

অতএব, অনুগ্রহপূর্বক আমাকে উক্ত $daysBn দিনের ছুটি মঞ্জুর করে বাধিত করবেন।

বিনীত নিবেদক,
${p.fullName}
${p.designation}
${p.organizationName}'''
              : '''To,
The Head of Department / Authority
${p.organizationName}

Subject: Application for ${selectedType.labelEn}.

Sir/Madam,
I respectfully request $daysRaw day(s) of ${selectedType.labelEn} starting from ... due to urgent personal/family reasons.

Kindly approve my leave request and oblige.

Sincerely,
${p.fullName}
${p.designation}
${p.organizationName}''';

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    lang.tr(
                      'Leave Application Generator',
                      'ছুটির আবেদনপত্র জেনারেটর',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<LeaveType>(
                    initialValue: selectedType,
                    decoration: InputDecoration(
                      labelText: lang.tr('Leave Type', 'ছুটির ধরন'),
                    ),
                    items: LeaveType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.label(bn)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: daysCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: lang.tr('Number of Days', 'দিনের সংখ্যা'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(draft),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: draft));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text(
                            lang.tr(
                              'Application copied to clipboard',
                              'আবেদনপত্র কপি করা হয়েছে',
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(lang.tr('Copy Application', 'আবেদন কপি করুন')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openArrearCalculator() {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final profile = widget.viewModel.profile;
    final defaultDrawn =
        (profile.pre2026Basic != null && profile.pre2026Basic! > 0)
        ? profile.pre2026Basic!
        : profile.basicSalary;
    final drawnBasicCtrl = TextEditingController(
      text: defaultDrawn.toStringAsFixed(0),
    );
    var fromMonth = DateTime(2026, 7, 1);
    var toMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    if (toMonth.isBefore(fromMonth)) {
      toMonth = DateTime(2026, 12, 1);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final drawn =
              double.tryParse(drawnBasicCtrl.text.trim()) ?? defaultDrawn;
          final report = ServiceCalculator.calculateArrearReport(
            profile: profile,
            fromMonth: fromMonth,
            toMonth: toMonth,
            drawnBasicSalary: drawn,
          );
          final primary = Theme.of(context).colorScheme.primary;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    lang.tr(
                      'Arrear Salary Calculator & Report',
                      'বকেয়া বেতন (Arrear) ক্যালকুলেটর ও রিপোর্ট',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range_rounded, size: 17),
                          label: Text(
                            '${lang.tr('From', 'শুরু')}: ${BnFormatters.monthYear(fromMonth, isBn: bn)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: fromMonth,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setModalState(() {
                                fromMonth = DateTime(
                                  picked.year,
                                  picked.month,
                                  1,
                                );
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.event_rounded, size: 17),
                          label: Text(
                            '${lang.tr('To', 'শেষ')}: ${BnFormatters.monthYear(toMonth, isBn: bn)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: toMonth,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setModalState(() {
                                toMonth = DateTime(
                                  picked.year,
                                  picked.month,
                                  1,
                                );
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: drawnBasicCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: lang.tr(
                        'Already Drawn Basic Salary (৳)',
                        'পূর্বের উত্তোলিত মূল বেতন (৳)',
                      ),
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: primary.withValues(alpha: 0.08),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.tr('Months Count:', 'মোট মাস:')),
                              Text(
                                BnFormatters.number(
                                  report.rows.length,
                                  isBn: bn,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                lang.tr(
                                  'Basic Salary Arrear:',
                                  'মূল বেতন বকেয়া:',
                                ),
                              ),
                              Text(
                                BnFormatters.taka(
                                  report.totalBasicArrear,
                                  isBn: bn,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          if (report.totalAllowanceArrear > 0) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  lang.tr(
                                    'Allowances Arrear:',
                                    'ভাতা পার্থক্য বকেয়া:',
                                  ),
                                ),
                                Text(
                                  BnFormatters.taka(
                                    report.totalAllowanceArrear,
                                    isBn: bn,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                lang.tr(
                                  'Net Payable Arrear:',
                                  'মোট প্রাপ্য বকেয়া:',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                BnFormatters.taka(report.totalArrear, isBn: bn),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (report.rows.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 190),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).dividerColor.withValues(alpha: 0.4),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: report.rows.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final r = report.rows[idx];
                          return ListTile(
                            dense: true,
                            title: Text(
                              BnFormatters.monthYear(r.month, isBn: bn),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              '${BnFormatters.taka(r.dueBasic, isBn: bn)} − ${BnFormatters.taka(r.drawnBasic, isBn: bn)}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: Text(
                              '+${BnFormatters.taka(r.monthArrear, isBn: bn)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: Text(
                            lang.tr('Copy', 'কপি'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: report.rows.isEmpty
                              ? null
                              : () {
                                  final buf = StringBuffer()
                                    ..writeln(
                                      lang.tr(
                                        'Arrear Salary Report',
                                        'বকেয়া বেতন রিপোর্ট',
                                      ),
                                    )
                                    ..writeln(
                                      '${BnFormatters.monthYear(fromMonth, isBn: bn)} - ${BnFormatters.monthYear(toMonth, isBn: bn)}',
                                    );
                                  for (final r in report.rows) {
                                    buf.writeln(
                                      '${BnFormatters.monthYear(r.month, isBn: bn)}: +${BnFormatters.taka(r.monthArrear, isBn: bn)}',
                                    );
                                  }
                                  buf.writeln(
                                    '${lang.tr('Total', 'সর্বমোট')}: ${BnFormatters.taka(report.totalArrear, isBn: bn)}',
                                  );
                                  Clipboard.setData(
                                    ClipboardData(text: buf.toString()),
                                  );
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(
                                    this.context,
                                  ).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(
                                        lang.tr(
                                          'Arrear report copied',
                                          'বকেয়া রিপোর্ট কপি হয়েছে',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          icon: const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 18,
                          ),
                          label: Text(
                            lang.tr(
                              'Arrear Report (PDF)',
                              'বকেয়া রিপোর্ট (PDF)',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: report.rows.isEmpty
                              ? null
                              : () async {
                                  final messenger = ScaffoldMessenger.of(
                                    this.context,
                                  );
                                  final bytes =
                                      await PayslipPdfService.buildArrearReportPdf(
                                        profile: profile,
                                        fromMonth: fromMonth,
                                        toMonth: toMonth,
                                        rows: report.rows,
                                        totalBasicArrear:
                                            report.totalBasicArrear,
                                        totalAllowanceArrear:
                                            report.totalAllowanceArrear,
                                        totalArrear: report.totalArrear,
                                      );
                                  await Printing.sharePdf(
                                    bytes: bytes,
                                    filename: 'arrear_salary_report.pdf',
                                  );
                                  messenger.showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(
                                        lang.tr(
                                          'Arrear PDF ready',
                                          'বকেয়া পিডিএফ প্রস্তুত',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.viewModel,
        widget.languageController,
      ]),
      builder: (context, _) {
        final lang = widget.languageController;
        final bn = lang.isBn;
        final tokens = context.tokens;
        final reminders = widget.viewModel.remindersFor(isBn: bn);
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final cardHeight = (122.0 * textScale.clamp(1.0, 1.45)).ceilToDouble();
        final q = _searchQuery.trim().toLowerCase();

        final financeTools = <_ToolSpec>[
          _ToolSpec(
            icon: Icons.table_chart_rounded,
            titleEn: 'Pay Scale Guide',
            titleBn: 'পে-স্কেল গাইড',
            subtitleEn: '20 Grades & Steps',
            subtitleBn: '১-২০ গ্রেড ও ইনক্রিমেন্ট',
            color: tokens.primary,
            onTap: _openPayScaleExplorer,
          ),
          _ToolSpec(
            icon: Icons.receipt_rounded,
            titleEn: 'Tax & GPF',
            titleBn: 'আয়কর ও জিপিএফ',
            subtitleEn: 'Annual Estimator',
            subtitleBn: 'বাৎসরিক হিসাব',
            color: tokens.secondaryAccent,
            onTap: _openTaxAndGpfEstimator,
          ),
          _ToolSpec(
            icon: Icons.request_quote_rounded,
            titleEn: 'Arrear Calc',
            titleBn: 'বকেয়া বেতন',
            subtitleEn: 'Due vs Drawn Report',
            subtitleBn: 'বকেয়া হিসাব ও PDF',
            color: tokens.warning,
            onTap: _openArrearCalculator,
          ),
          _ToolSpec(
            icon: Icons.celebration_rounded,
            titleEn: 'Bonus Tracker',
            titleBn: 'উৎসব ও বৈশাখী ভাতা',
            subtitleEn: 'Eid x2 & Boishakhi',
            subtitleBn: '২ উৎসব + ২০% বৈশাখী',
            color: tokens.purple,
            onTap: () => openFestivalBonusSheet(
              context: context,
              viewModel: widget.viewModel,
              lang: lang,
            ),
          ),
          _ToolSpec(
            icon: Icons.flight_takeoff_rounded,
            titleEn: 'TA/DA Tour Bill',
            titleBn: 'টিএ/ডিএ ভ্রমণ বিল',
            subtitleEn: 'Grade Rate & PDF',
            subtitleBn: 'গ্রেডভিত্তিক বিল ও PDF',
            color: tokens.primary,
            onTap: () => openTaDaCalculatorSheet(
              context: context,
              viewModel: widget.viewModel,
              lang: lang,
            ),
          ),
        ];

        final careerTools = <_ToolSpec>[
          _ToolSpec(
            icon: Icons.account_balance_rounded,
            titleEn: 'Pension & Gratuity',
            titleBn: 'পেনশন ও গ্র্যাচুইটি',
            subtitleEn: 'Retirement Benefit',
            subtitleBn: 'অবসর সুবিধা হিসাব',
            color: tokens.warning,
            onTap: _openPensionEstimator,
          ),
          _ToolSpec(
            icon: Icons.calculate_rounded,
            titleEn: 'Age & Service',
            titleBn: 'বয়স ও মেয়াদ',
            subtitleEn: 'Date Duration Calc',
            subtitleBn: 'তারিখ ব্যবধান হিসাব',
            color: tokens.secondaryAccent,
            onTap: _openDurationCalculator,
          ),
          _ToolSpec(
            icon: Icons.work_history_rounded,
            titleEn: 'Career & TIN',
            titleBn: 'সার্ভিস হিস্ট্রি ও TIN',
            subtitleEn: 'Timeline & Bank EFT',
            subtitleBn: 'প্রমোশন, TIN ও ব্যাংক',
            color: tokens.purple,
            onTap: () => openCareerAndTinSheet(
              context: context,
              viewModel: widget.viewModel,
              lang: lang,
            ),
          ),
        ];

        final utilityTools = <_ToolSpec>[
          _ToolSpec(
            icon: Icons.description_rounded,
            titleEn: 'Leave Letter',
            titleBn: 'ছুটির আবেদন',
            subtitleEn: 'Instant Template',
            subtitleBn: 'অফিসিয়াল টেমপ্লেট',
            color: tokens.purple,
            onTap: _openLeaveApplicationGenerator,
          ),
          _ToolSpec(
            icon: Icons.calendar_month_rounded,
            titleEn: 'Holidays (Govt/Org)',
            titleBn: 'সরকারি ও নিজ ছুটি',
            subtitleEn: 'Custom & Govt Calendar',
            subtitleBn: 'সরকারি ও প্রতিষ্ঠান ক্যালেন্ডার',
            color: tokens.success,
            onTap: () => openGovtHolidaySheet(
              context: context,
              viewModel: widget.viewModel,
              lang: lang,
            ),
          ),
          _ToolSpec(
            icon: Icons.mosque_rounded,
            titleEn: 'Prayer Times',
            titleBn: 'নামাজের সময়সূচী',
            subtitleEn: 'Aladhan Live & Offline',
            subtitleBn: 'সেহরি, ইফতার ও ওয়াক্ত',
            color: tokens.primary,
            onTap: () => showPrayerTimesSheet(context: context, lang: lang),
          ),
          _ToolSpec(
            icon: Icons.groups_rounded,
            titleEn: 'Community',
            titleBn: 'সহকর্মী ও কমিউনিটি',
            subtitleEn: 'Colleagues, Call & WhatsApp',
            subtitleBn: 'অফিস ও এলাকার সহকর্মী',
            color: tokens.secondaryAccent,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => CommunityScreen(
                  myProfile: widget.viewModel.profile,
                  languageController: lang,
                ),
              ),
            ),
          ),
          _ToolSpec(
            icon: Icons.folder_shared_rounded,
            titleEn: 'Document Vault',
            titleBn: 'ডকুমেন্ট ভল্ট',
            subtitleEn: 'NID, TIN & Orders',
            subtitleBn: 'NID, নিয়োগপত্র ও সনদ',
            color: tokens.primary,
            onTap: () => openDocumentVaultSheet(
              context: context,
              viewModel: widget.viewModel,
              lang: lang,
            ),
          ),
        ];

        final categories =
            <({String title, IconData icon, List<_ToolSpec> items})>[
              (
                title: lang.tr('Salary & Finance', 'বেতন ও অর্থসংক্রান্ত'),
                icon: Icons.account_balance_wallet_outlined,
                items: financeTools.where((t) => t.matches(q)).toList(),
              ),
              (
                title: lang.tr('Retirement & Career', 'অবসর ও চাকরি জীবন'),
                icon: Icons.work_outline_rounded,
                items: careerTools.where((t) => t.matches(q)).toList(),
              ),
              (
                title: lang.tr('Documents & Utilities', 'নথিপত্র ও অন্যান্য'),
                icon: Icons.folder_open_rounded,
                items: utilityTools.where((t) => t.matches(q)).toList(),
              ),
            ].where((c) => c.items.isNotEmpty).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            AppSectionHeader(
              title: lang.tr(
                'Employee Utility Tools',
                'চাকরিজীবীদের প্রয়োজনীয় টুলস',
              ),
              subtitle: lang.tr(
                'Calculators, pay scale references & official templates',
                'বেতন হিসাব, পে-স্কেল নির্দেশিকা ও অফিসিয়াল টেমপ্লেট',
              ),
              icon: Icons.calculate_outlined,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: lang.tr(
                  'Search tools (e.g. Arrear, Bonus, Holiday)...',
                  'টুলস খুঁজুন (যেমন: বকেয়া, ভাতা, ছুটি)...',
                ),
                prefixIcon: Icon(Icons.search_rounded, color: tokens.primary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            if (categories.isEmpty)
              AppSurfaceCard(
                child: AppEmptyState(
                  icon: Icons.search_off_rounded,
                  title: lang.tr(
                    'No matching tools found',
                    'অনুরূপ কোনো টুলস পাওয়া যায়নি',
                  ),
                  subtitle: lang.tr(
                    'Try searching another keyword or clear your search filter.',
                    'অন্য কোনো শব্দ দিয়ে খুঁজুন অথবা সার্চ ফিল্টার মুছে ফেলুন।',
                  ),
                  action: TextButton(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Text(lang.tr('Reset Search', 'সব দেখুন')),
                  ),
                ),
              )
            else
              for (final cat in categories) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(cat.icon, size: 17, color: tokens.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          cat.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cat.items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: cardHeight,
                  ),
                  itemBuilder: (_, idx) {
                    final tool = cat.items[idx];
                    return _ToolCard(
                      icon: tool.icon,
                      title: bn ? tool.titleBn : tool.titleEn,
                      subtitle: bn ? tool.subtitleBn : tool.subtitleEn,
                      color: tool.color,
                      onTap: tool.onTap,
                    );
                  },
                ),
                const SizedBox(height: 18),
              ],
            AppSectionHeader(
              title: lang.tr('Smart Reminders', 'স্মার্ট রিমাইন্ডার তালিকা'),
              icon: Icons.notifications_active_outlined,
              trailing: FilledButton.tonalIcon(
                onPressed: _showAddReminderDialog,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.add_alarm_rounded, size: 17),
                label: Text(lang.tr('Add', 'যোগ করুন')),
              ),
            ),
            const SizedBox(height: 10),
            if (reminders.isEmpty)
              AppSurfaceCard(
                child: AppEmptyState(
                  icon: Icons.alarm_off_rounded,
                  title: lang.tr(
                    'No active reminders',
                    'কোনো সক্রিয় রিমাইন্ডার নেই',
                  ),
                ),
              ),
            for (final rem in reminders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      if (rem.isAutoGenerated)
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: tokens.softTint,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: tokens.primary,
                            size: 19,
                          ),
                        )
                      else
                        Checkbox(
                          value: rem.isCompleted,
                          onChanged: (_) =>
                              widget.viewModel.toggleCustomReminder(rem.id),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rem.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: tokens.textPrimary,
                                decoration: rem.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${BnFormatters.date(rem.dueDate, isBn: bn)} • ${rem.description}',
                              style: AppTypography.tabular(
                                TextStyle(
                                  fontSize: 12,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (rem.isAutoGenerated)
                        StatusBadge(
                          label: rem.category.label(bn),
                          tone: AppStatusTone.primary,
                          compact: true,
                        )
                      else
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: tokens.error,
                          ),
                          onPressed: () async {
                            final ok = await ConfirmationBottomSheet.show(
                              context: context,
                              title: lang.tr(
                                'Delete Reminder?',
                                'রিমাইন্ডার মুছে ফেলবেন?',
                              ),
                              message: lang.tr(
                                'Remove "${rem.title}" from your reminders?',
                                '"${rem.title}" রিমাইন্ডারটি মুছে ফেলবেন?',
                              ),
                              confirmLabel: lang.tr('Delete', 'মুছুন'),
                              cancelLabel: lang.tr('Cancel', 'বাতিল'),
                            );
                            if (ok) {
                              await widget.viewModel.deleteCustomReminder(
                                rem.id,
                              );
                            }
                          },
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
}

class _ToolSpec {
  const _ToolSpec({
    required this.icon,
    required this.titleEn,
    required this.titleBn,
    required this.subtitleEn,
    required this.subtitleBn,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String titleEn;
  final String titleBn;
  final String subtitleEn;
  final String subtitleBn;
  final Color color;
  final VoidCallback onTap;

  bool matches(String query) {
    if (query.isEmpty) return true;
    return titleEn.toLowerCase().contains(query) ||
        titleBn.toLowerCase().contains(query) ||
        subtitleEn.toLowerCase().contains(query) ||
        subtitleBn.toLowerCase().contains(query);
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
