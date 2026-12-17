import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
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
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.date_range_rounded),
                  title: Text(lang.tr('Start Date', 'শুরুর তারিখ')),
                  subtitle: Text(BnFormatters.date(startDate, isBn: bn)),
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
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: lang.tr('Total Days', 'মোট দিন'),
                  ),
                ),
                const SizedBox(height: 10),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              lang.tr('Leave record saved', 'ছুটির তথ্য সংরক্ষিত হয়েছে'),
            ),
          ),
        );
      }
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
        final p = vm.profile;
        final rec = vm.recreationLeave;
        final ret = vm.retirementTimeline;
        final customDays = int.tryParse(_customEncashDaysCtrl.text.trim()) ??
            vm.earnedLeaveRemaining;
        final encashValue = ServiceCalculator.calculateLeaveEncashment(
          basicSalary: p.basicSalary,
          eligibleDays: customDays,
        );
        final primary = Theme.of(context).colorScheme.primary;

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showAddLeaveDialog,
            icon: const Icon(Icons.add_rounded),
            label: Text(lang.tr('Add Leave', 'ছুটি যোগ করুন')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.event_note_rounded, color: primary),
                          const SizedBox(width: 8),
                          Text(
                            '${lang.tr('Casual Leave', 'নৈমিত্তিক ছুটি')} (${BnFormatters.number(p.casualLeaveLimit, isBn: bn)} ${lang.tr('days/yr', 'দিন/বছর')})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${lang.tr('Used', 'ব্যবহৃত')}: ${BnFormatters.number(vm.casualLeaveUsedThisYear, isBn: bn)} ${lang.tr('days', 'দিন')}',
                          ),
                          Text(
                            '${lang.tr('Remaining', 'অবশিষ্ট')}: ${BnFormatters.number(vm.casualLeaveRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: p.casualLeaveLimit > 0
                            ? (vm.casualLeaveUsedThisYear / p.casualLeaveLimit)
                                .clamp(0.0, 1.0)
                            : 0,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.monetization_on_outlined,
                            color: AppTheme.accentGold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lang.tr(
                                'Earned Leave & Encashment',
                                'অর্জিত ছুটি ও নগদায়ন (Leave Encashment)',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${lang.tr('Current Earned Leave Balance', 'বর্তমান জমাকৃত অর্জিত ছুটি')}: ${BnFormatters.number(vm.earnedLeaveRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
                      ),
                      Text(
                        '${lang.tr('PRL', 'পিআরএল')}: ${BnFormatters.date(ret.prlStartDate, isBn: bn)} • ${lang.tr('Retirement', 'অবসর')}: ${BnFormatters.date(ret.finalRetirementDate, isBn: bn)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _customEncashDaysCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Encashable Days (Max 540 days / 18 mos)',
                            'নগদায়নযোগ্য দিন (সর্বোচ্চ ৫৪০ দিন / ১৮ মাস)',
                          ),
                          hintText: '${vm.earnedLeaveRemaining}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Estimated Encashment:',
                                'সম্ভাব্য ছুটি নগদায়ন অর্থ:',
                              ),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              BnFormatters.taka(encashValue, isBn: bn),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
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
              const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final schedule =
                      ServiceCalculator.calculateUpcomingRecreationCycles(p);
                  return Card(
                    child: ListTile(
                      onTap: () => openRecreationScheduleSheet(
                        context: context,
                        profile: p,
                        lang: lang,
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFF3D6),
                        child: Icon(
                          Icons.beach_access_rounded,
                          color: AppTheme.accentGold,
                        ),
                      ),
                      title: Text(
                        lang.tr(
                          'Recreation Leave (3-Year Cycle)',
                          'শ্রান্তি বিনোদন ছুটি (৩ বছর পর পর)',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${lang.tr('Next Date', 'পরবর্তী তারিখ')}: ${BnFormatters.date(rec.nextEligibleDate, isBn: bn)}\n'
                        '${lang.tr('Remaining', 'বাকি আছে')}: ${BnFormatters.number(schedule.remainingCount, isBn: bn)} ${lang.tr('cycles • Tap to view dates', 'টি • সব তারিখ দেখতে ট্যাপ করুন')}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                lang.tr('Leave History', 'ছুটির ইতিহাস'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (vm.leaves.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      lang.tr(
                        'No leave records yet.',
                        'এখনো কোনো ছুটির রেকর্ড নেই।',
                      ),
                    ),
                  ),
                ),
              for (final lv in vm.leaves)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: primary.withValues(alpha: 0.14),
                      child: Text(
                        BnFormatters.number(lv.days, isBn: bn),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ),
                    title: Text(
                      '${lv.type.label(bn)} (${BnFormatters.number(lv.days, isBn: bn)} ${lang.tr('days', 'দিন')})',
                    ),
                    subtitle: Text(
                      '${BnFormatters.date(lv.startDate, isBn: bn)} • ${lv.reason}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await vm.deleteLeaveRecord(lv.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              content: Text(
                                lang.tr('Leave deleted', 'ছুটি মুছে ফেলা হয়েছে'),
                              ),
                            ),
                          );
                        }
                      },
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
