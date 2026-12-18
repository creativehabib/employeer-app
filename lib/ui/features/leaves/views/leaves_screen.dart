import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/tools/views/employee_extra_tools.dart';

class LeavesScreen extends StatefulWidget {
  const LeavesScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;

  @override
  State<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends State<LeavesScreen> {
  final _customEncashDaysCtrl = TextEditingController();

  @override
  void dispose() {
    _customEncashDaysCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddLeaveDialog() async {
    final lang = widget.languageController;
    final bn = lang.isBn;
    var leaveType = LeaveType.casual;
    var startDate = DateTime.now();
    final daysCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController();

    final created = await showDialog<LeaveRecord>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(lang.tr('Log Leave Entry', 'নতুন ছুটি এন্ট্রি দিন')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<LeaveType>(
                  initialValue: leaveType,
                  isExpanded: true,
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
                    if (v != null) setModalState(() => leaveType = v);
                  },
                ),
                const SizedBox(height: 12),
                AppDatePickerField(
                  label: lang.tr('Start Date', 'শুরুর তারিখ'),
                  valueText: BnFormatters.date(startDate, isBn: bn),
                  icon: Icons.date_range_rounded,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: startDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) {
                      setModalState(() => startDate = picked);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: AppTypography.amount(context, fontSize: 15),
                  decoration: InputDecoration(
                    labelText: lang.tr('Total Days', 'মোট দিন'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: InputDecoration(
                    labelText: lang.tr('Reason / Note', 'কারণ / মন্তব্য'),
                  ),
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
                final days = int.tryParse(daysCtrl.text.trim()) ?? 0;
                if (days <= 0) return;
                Navigator.pop(
                  context,
                  LeaveRecord(
                    id: 'lv_${DateTime.now().millisecondsSinceEpoch}',
                    type: leaveType,
                    startDate: startDate,
                    days: days,
                    reason: reasonCtrl.text.trim().isEmpty
                        ? leaveType.label(bn)
                        : reasonCtrl.text.trim(),
                  ),
                );
              },
              child: Text(lang.tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );

    if (created != null) {
      await widget.viewModel.addLeaveRecord(created);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(
                lang.tr('Leave entry recorded', 'ছুটির রেকর্ড যুক্ত হয়েছে'),
              ),
            ),
          );
      }
    }
  }

  Future<void> _confirmDeleteLeave(LeaveRecord lv) async {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final confirmed = await ConfirmationBottomSheet.show(
      context: context,
      title: lang.tr('Delete Leave Entry?', 'ছুটির রেকর্ড মুছে ফেলবেন?'),
      message: lang.tr(
        'Remove "${lv.type.label(bn)}" (${lv.days} days on ${BnFormatters.date(lv.startDate, isBn: false)}) from history?',
        '"${lv.type.label(bn)}" (${BnFormatters.number(lv.days, isBn: true)} দিন) ছুটির রেকর্ডটি ইতিহাস থেকে মুছে ফেলবেন?',
      ),
      confirmLabel: lang.tr('Delete', 'মুছুন'),
      cancelLabel: lang.tr('Cancel', 'বাতিল'),
    );
    if (!confirmed) return;

    await widget.viewModel.deleteLeaveRecord(lv.id);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(lang.tr('Leave deleted', 'ছুটি মুছে ফেলা হয়েছে')),
          ),
        );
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
        final tokens = context.tokens;
        final p = vm.profile;
        final rec = vm.recreationLeave;
        final ret = vm.retirementTimeline;
        final customDays =
            int.tryParse(_customEncashDaysCtrl.text.trim()) ??
            vm.earnedLeaveRemaining;
        final encashValue = ServiceCalculator.calculateLeaveEncashment(
          basicSalary: p.basicSalary,
          eligibleDays: customDays,
        );
        final clProgress = p.casualLeaveLimit > 0
            ? (vm.casualLeaveUsedThisYear / p.casualLeaveLimit).clamp(0.0, 1.0)
            : 0.0;
        final schedule = ServiceCalculator.calculateUpcomingRecreationCycles(p);

        final clTone = vm.casualLeaveRemaining <= 0
            ? AppStatusTone.error
            : vm.casualLeaveRemaining <= 4
            ? AppStatusTone.warning
            : AppStatusTone.success;

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showAddLeaveDialog,
            icon: const Icon(Icons.add_rounded),
            label: Text(lang.tr('Add Leave', 'ছুটি যোগ করুন')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // 1. Casual Leave Balance Card
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: tokens.softTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.event_note_rounded,
                            color: tokens.primary,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr('Casual Leave', 'নৈমিত্তিক ছুটি'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.5,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                '${BnFormatters.number(p.casualLeaveLimit, isBn: bn)} ${lang.tr('days annual quota', 'দিন বার্ষিক কোটা')}',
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
                        StatusBadge(
                          label:
                              '${BnFormatters.number(vm.casualLeaveRemaining, isBn: bn)} ${lang.tr('left', 'বাকি')}',
                          tone: clTone,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: clProgress,
                        minHeight: 9,
                        backgroundColor: tokens.surfaceMuted,
                        color: vm.casualLeaveRemaining <= 4
                            ? tokens.warning
                            : tokens.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${lang.tr('Used', 'ব্যবহৃত')}: ${BnFormatters.number(vm.casualLeaveUsedThisYear, isBn: bn)} ${lang.tr('days', 'দিন')}',
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${lang.tr('Remaining', 'অবশিষ্ট')}: ${BnFormatters.number(vm.casualLeaveRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
                            textAlign: TextAlign.end,
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Earned Leave & Encashment Card
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: tokens.warningSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.monetization_on_outlined,
                            color: tokens.warning,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            lang.tr(
                              'Earned Leave & Encashment',
                              'অর্জিত ছুটি ও নগদায়ন (Leave Encashment)',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _MiniDateStat(
                                  label: lang.tr(
                                    'EL Balance',
                                    'জমাকৃত অর্জিত ছুটি',
                                  ),
                                  value:
                                      '${BnFormatters.number(vm.earnedLeaveRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
                                  highlightColor: tokens.primary,
                                ),
                              ),
                              Expanded(
                                child: _MiniDateStat(
                                  label: lang.tr('PRL Start', 'পিআরএল শুরু'),
                                  value: BnFormatters.date(
                                    ret.prlStartDate,
                                    isBn: bn,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${lang.tr('Final Retirement', 'চূড়ান্ত অবসর')}: ${BnFormatters.date(ret.finalRetirementDate, isBn: bn)}',
                              style: AppTypography.tabular(
                                TextStyle(
                                  fontSize: 12,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _customEncashDaysCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: AppTypography.amount(context, fontSize: 15),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: lang.tr(
                          'Encashable Days (Max 540 days / 18 mos)',
                          'নগদায়নযোগ্য দিন (সর্বোচ্চ ৫৪০ দিন / ১৮ মাস)',
                        ),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        hintText:
                            '${vm.earnedLeaveRemaining} ${lang.tr('days (your balance)', 'দিন (বর্তমান জমা)')}',
                        suffixText: lang.tr('days', 'দিন'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.softTint,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: tokens.primary.withValues(alpha: 0.24),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              lang.tr(
                                'Estimated Encashment',
                                'সম্ভাব্য ছুটি নগদায়ন অর্থ',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: tokens.deep,
                              ),
                            ),
                          ),
                          Text(
                            BnFormatters.taka(encashValue, isBn: bn),
                            style: AppTypography.amount(
                              context,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: tokens.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Recreation Leave Cycle Card -> opens Timeline Sheet
              AppSurfaceCard(
                onTap: () => openRecreationScheduleSheet(
                  context: context,
                  profile: p,
                  lang: lang,
                  leaves: vm.leaves,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: rec.isCurrentlyDue
                            ? tokens.successSoft
                            : tokens.warningSoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.beach_access_rounded,
                        color: rec.isCurrentlyDue
                            ? tokens.success
                            : tokens.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr(
                              'Recreation Leave (3-Year Cycle)',
                              'শ্রান্তি বিনোদন ছুটি (৩ বছর পর পর)',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${lang.tr('Next Date', 'পরবর্তী তারিখ')}: ${BnFormatters.date(rec.nextEligibleDate, isBn: bn)}',
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${lang.tr('Remaining', 'বাকি আছে')}: ${BnFormatters.number(schedule.remainingCount, isBn: bn)} ${lang.tr('cycles • Tap to view timeline', 'টি • টাইমলাইন দেখতে ট্যাপ করুন')}',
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
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              AppSectionHeader(
                title: lang.tr('Leave History', 'ছুটির ইতিহাস'),
                icon: Icons.history_rounded,
                trailing: vm.leaves.isEmpty
                    ? null
                    : StatusBadge(
                        label:
                            '${BnFormatters.number(vm.leaves.length, isBn: bn)} ${lang.tr('entries', 'টি')}',
                        tone: AppStatusTone.neutral,
                        compact: true,
                      ),
              ),
              const SizedBox(height: 10),
              if (vm.leaves.isEmpty)
                AppSurfaceCard(
                  child: AppEmptyState(
                    icon: Icons.event_busy_outlined,
                    title: lang.tr(
                      'No leave records yet.',
                      'এখনো কোনো ছুটির রেকর্ড নেই।',
                    ),
                    subtitle: lang.tr(
                      'Tap "Add Leave" below to record Casual, Earned, or Recreation leave.',
                      'নৈমিত্তিক, অর্জিত বা শ্রান্তি বিনোদন ছুটি যুক্ত করতে নিচের বাটনে ট্যাপ করুন।',
                    ),
                  ),
                ),
              for (final lv in vm.leaves)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppSurfaceCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: tokens.softTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                BnFormatters.number(lv.days, isBn: bn),
                                style: AppTypography.amount(
                                  context,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.primary,
                                ),
                              ),
                              Text(
                                lang.tr('d', 'দিন'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${lv.type.label(bn)} (${BnFormatters.number(lv.days, isBn: bn)} ${lang.tr('days', 'দিন')})',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${BnFormatters.date(lv.startDate, isBn: bn)} • ${lv.reason}',
                                style: AppTypography.tabular(
                                  TextStyle(
                                    fontSize: 12.5,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: lang.tr('Delete', 'মুছুন'),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: tokens.error,
                          ),
                          onPressed: () => _confirmDeleteLeave(lv),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniDateStat extends StatelessWidget {
  const _MiniDateStat({
    required this.label,
    required this.value,
    this.highlightColor,
  });

  final String label;
  final String value;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.tabular(
            TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: highlightColor ?? tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
