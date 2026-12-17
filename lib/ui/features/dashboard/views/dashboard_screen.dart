import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/core/widgets/metric_card.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/tools/views/employee_extra_tools.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
    required this.themeController,
    required this.onOpenProfile,
    required this.onNavigateTab,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;
  final ThemeController themeController;
  final VoidCallback onOpenProfile;
  final ValueChanged<int> onNavigateTab;

  void _showUpdateDialog(BuildContext context, AppUpdateInfo info) {
    showAppUpdateDialog(
      context,
      info: info,
      lang: languageController,
      isAdminPreview: viewModel.profile.isAdmin,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        viewModel,
        languageController,
        themeController,
      ]),
      builder: (context, _) {
        final lang = languageController;
        final bn = lang.isBn;
        final preset = themeController.colorPreset;
        final p = viewModel.profile;
        final currentSlip = viewModel.payslip(forNextMonth: false, isBn: bn);
        final nextSlip = viewModel.payslip(forNextMonth: true, isBn: bn);
        final rec = viewModel.recreationLeave;
        final ret = viewModel.retirementTimeline;
        final inc = viewModel.nextIncrement;
        final service = viewModel.serviceDuration;
        final upcomingReminders = viewModel
            .remindersFor(isBn: bn)
            .where((r) => !r.isCompleted)
            .take(3)
            .toList();
        final updateInfo = viewModel.appUpdateInfo;

        final totalCareerDays =
            ret.finalRetirementDate.difference(p.joiningDate).inDays;
        final careerProgress = totalCareerDays > 0
            ? (service.totalDays / totalCareerDays).clamp(0.0, 1.0)
            : 0.0;

        return RefreshIndicator(
          onRefresh: viewModel.loadWorkspace,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (updateInfo != null && updateInfo.isUpdateAvailable) ...[
                _AppUpdateBanner(
                  info: updateInfo,
                  lang: lang,
                  onTap: () => _showUpdateDialog(context, updateInfo),
                ),
                const SizedBox(height: 14),
              ],
              _ProfileHeaderCard(
                fullName: p.fullName,
                photoBase64: p.photoBase64,
                designation: p.designation,
                organization: '${p.organizationName} • ${p.organizationType.label(bn)}',
                isVerified: p.isEmailVerified,
                isAdmin: p.isAdmin,
                lang: lang,
                preset: preset,
                onEdit: onOpenProfile,
              ),
              const SizedBox(height: 14),
              _SalaryHeroCard(
                monthLabel: BnFormatters.monthYear(
                  currentSlip.monthDate,
                  isBn: bn,
                ),
                netSalary: currentSlip.netSalary,
                grossSalary: currentSlip.grossSalary,
                totalDeductions: currentSlip.totalDeductions,
                nextMonthNet: nextSlip.netSalary,
                lang: lang,
                preset: preset,
                isBn: bn,
                onTapPayslip: () => onNavigateTab(1),
              ),
              const SizedBox(height: 14),
              _CareerProgressCard(
                progress: careerProgress,
                retirementAge: p.retirementAge,
                remainingText: BnFormatters.duration(
                  ret.remainingDuration,
                  isBn: bn,
                ),
                lang: lang,
                isBn: bn,
                accent: preset.primary,
              ),
              const SizedBox(height: 18),
              Text(
                lang.tr(
                  'Service Milestones & Calculations',
                  'চাকরির মূল সময়রেখা ও হিসাব',
                ),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 680;
                  final cards = [
                    MetricCard(
                      title: lang.tr('Total Service Length', 'মোট চাকরিকাল'),
                      value: BnFormatters.duration(service, isBn: bn),
                      subtitle:
                          '${lang.tr('Joined', 'যোগদান')}: ${BnFormatters.date(p.joiningDate, isBn: bn)}',
                      icon: Icons.timeline_rounded,
                      accentColor: preset.primary,
                      onTap: onOpenProfile,
                    ),
                    MetricCard(
                      title: lang.tr(
                        'Next Recreation Leave',
                        'পরবর্তী শ্রান্তি বিনোদন',
                      ),
                      value: BnFormatters.date(rec.nextEligibleDate, isBn: bn),
                      badgeText:
                          '${BnFormatters.number(ServiceCalculator.calculateUpcomingRecreationCycles(p).remainingCount, isBn: bn)} ${lang.tr('Left', 'টি বাকি')}',
                      subtitle: rec.isCurrentlyDue
                          ? lang.tr(
                              'Eligible now! Tap for all dates',
                              'আবেদনের সময় হয়েছে! সব তারিখ দেখুন',
                            )
                          : lang.tr(
                              '${rec.daysRemaining} days • Tap for full list',
                              'বাকি ${BnFormatters.number(rec.daysRemaining)} দিন • সব তারিখ দেখুন',
                            ),
                      icon: Icons.beach_access_rounded,
                      accentColor: AppTheme.accentGold,
                      onTap: () => openRecreationScheduleSheet(
                        context: context,
                        profile: p,
                        lang: lang,
                      ),
                    ),
                    MetricCard(
                      title: lang.tr(
                        'PRL & Retirement Date',
                        'অবসর ও পিআরএল তারিখ',
                      ),
                      value: BnFormatters.date(
                        ret.finalRetirementDate,
                        isBn: bn,
                      ),
                      badgeText: '${BnFormatters.number(p.retirementAge, isBn: bn)} ${lang.tr('yrs', 'বছর')}',
                      subtitle:
                          '${lang.tr('PRL', 'পিআরএল')}: ${BnFormatters.date(ret.prlStartDate, isBn: bn)}',
                      icon: Icons.event_repeat_rounded,
                      accentColor: AppTheme.infoBlue,
                      onTap: onOpenProfile,
                    ),
                    MetricCard(
                      title: lang.tr(
                        'Next Pay Scale Step',
                        'পরবর্তী পে-স্কেল ধাপ',
                      ),
                      value: BnFormatters.taka(inc.nextBasic, isBn: bn),
                      badgeText: inc.incrementAmount > 0
                          ? '+${BnFormatters.taka(inc.incrementAmount, isBn: bn)}'
                          : null,
                      subtitle: inc.phase3Base2027 != null &&
                              inc.july2027WithIncrement != null
                          ? '${inc.gradeTitle(bn)} • ${BnFormatters.date(inc.nextIncrementDate, isBn: bn)}\n'
                              '${lang.tr('Jul 2027', '১ জুলাই ২৭')}: ${BnFormatters.taka(inc.phase3Base2027!, isBn: bn)} → ${BnFormatters.taka(inc.july2027WithIncrement!, isBn: bn)}'
                          : '${inc.gradeTitle(bn)} • ${BnFormatters.date(inc.nextIncrementDate, isBn: bn)}',
                      icon: Icons.trending_up_rounded,
                      accentColor: Colors.teal.shade600,
                      onTap: () => onNavigateTab(1),
                    ),
                  ];

                  if (isWide) {
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.85,
                      children: cards,
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        cards[i],
                        if (i < cards.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (p.organizationType != OrganizationType.private &&
                  p.payGrade > 0) ...[
                _Jan2028SalaryPreviewCard(
                  jan2028Slip: viewModel.jan2028Payslip(isBn: bn),
                  postingArea: p.postingArea.label(bn),
                  lang: lang,
                  isBn: bn,
                  accent: preset.primary,
                  onTap: () => onNavigateTab(1),
                ),
                const SizedBox(height: 16),
              ],
              _LeaveSummaryCard(
                casualUsed: viewModel.casualLeaveUsedThisYear,
                casualLimit: p.casualLeaveLimit,
                earnedDays: viewModel.earnedLeaveRemaining,
                encashmentAmount: viewModel.earnedLeaveEncashmentValue,
                lang: lang,
                isBn: bn,
                accent: preset.primary,
                onTap: () => onNavigateTab(2),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr('Upcoming Reminders', 'আসন্ন রিমাইন্ডার'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateTab(3),
                    child: Text(lang.tr('View All', 'সব দেখুন')),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final reminder in upcomingReminders)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: preset.primary.withValues(alpha: 0.14),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: preset.primary,
                      ),
                    ),
                    title: Text(
                      reminder.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${BnFormatters.date(reminder.dueDate, isBn: bn)} • ${reminder.description}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

class _AppUpdateBanner extends StatelessWidget {
  const _AppUpdateBanner({
    required this.info,
    required this.lang,
    required this.onTap,
  });

  final AppUpdateInfo info;
  final LanguageController lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF9C6600), Color(0xFFD99B26)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.system_update_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${info.titleBn} (v${info.latestVersion})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (info.releaseNotesBn.isNotEmpty)
                        Text(
                          info.releaseNotesBn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lang.tr('Update', 'আপডেট'),
                    style: const TextStyle(
                      color: Color(0xFF744210),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.fullName,
    this.photoBase64,
    required this.designation,
    required this.organization,
    required this.isVerified,
    required this.isAdmin,
    required this.lang,
    required this.preset,
    required this.onEdit,
  });

  final String fullName;
  final String? photoBase64;
  final String designation;
  final String organization;
  final bool isVerified;
  final bool isAdmin;
  final LanguageController lang;
  final AppColorPreset preset;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: preset.primary.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: ProfileAvatar(
                fullName: fullName,
                photoBase64: photoBase64,
                radius: 24,
                backgroundColor: preset.primary.withValues(alpha: 0.14),
                foregroundColor: preset.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          fullName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: preset.primary,
                        ),
                      ],
                      if (isAdmin) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            lang.tr('Admin', 'অ্যাডমিন'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF9C6600),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    designation,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    organization,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: lang.tr('Edit Profile', 'প্রোফাইল এডিট'),
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _SalaryHeroCard extends StatelessWidget {
  const _SalaryHeroCard({
    required this.monthLabel,
    required this.netSalary,
    required this.grossSalary,
    required this.totalDeductions,
    required this.nextMonthNet,
    required this.lang,
    required this.preset,
    required this.isBn,
    required this.onTapPayslip,
  });

  final String monthLabel;
  final double netSalary;
  final double grossSalary;
  final double totalDeductions;
  final double nextMonthNet;
  final LanguageController lang;
  final AppColorPreset preset;
  final bool isBn;
  final VoidCallback onTapPayslip;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [preset.deep, preset.primary],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: preset.primary.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTapPayslip,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -24,
                child: CircleAvatar(
                  radius: 64,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${lang.tr('Net Monthly Salary', 'মাসিক নিট বেতন')} ($monthLabel)',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                lang.tr('Payslip', 'পে-স্লিপ'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: Colors.white,
                                size: 11,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      BnFormatters.taka(netSalary, isBn: isBn),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 33,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _heroStat(
                              lang.tr('Gross Pay', 'মোট বেতন'),
                              BnFormatters.taka(grossSalary, isBn: isBn),
                            ),
                          ),
                          Expanded(
                            child: _heroStat(
                              lang.tr('Deductions', 'মোট কর্তন'),
                              BnFormatters.taka(totalDeductions, isBn: isBn),
                            ),
                          ),
                          Expanded(
                            child: _heroStat(
                              lang.tr('Next Month', 'পরবর্তী মাস'),
                              BnFormatters.taka(nextMonthNet, isBn: isBn),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CareerProgressCard extends StatelessWidget {
  const _CareerProgressCard({
    required this.progress,
    required this.retirementAge,
    required this.remainingText,
    required this.lang,
    required this.isBn,
    required this.accent,
  });

  final double progress;
  final int retirementAge;
  final String remainingText;
  final LanguageController lang;
  final bool isBn;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).toStringAsFixed(1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${lang.tr('Career Progress', 'চাকরির মেয়াদ অগ্রগতি')} (${BnFormatters.number(retirementAge, isBn: isBn)} ${lang.tr('yrs policy', 'বছর নীতি')})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${BnFormatters.digits(pct, isBn: isBn)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: accent,
                backgroundColor: accent.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${lang.tr('Remaining until retirement', 'অবসর পর্যন্ত বাকি')}: $remainingText',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaveSummaryCard extends StatelessWidget {
  const _LeaveSummaryCard({
    required this.casualUsed,
    required this.casualLimit,
    required this.earnedDays,
    required this.encashmentAmount,
    required this.lang,
    required this.isBn,
    required this.accent,
    required this.onTap,
  });

  final int casualUsed;
  final int casualLimit;
  final int earnedDays;
  final double encashmentAmount;
  final LanguageController lang;
  final bool isBn;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress =
        casualLimit > 0 ? (casualUsed / casualLimit).clamp(0.0, 1.0) : 0.0;
    final remaining = (casualLimit - casualUsed).clamp(0, casualLimit);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr(
                      'Leave & Encashment Overview',
                      'ছুটি ও নগদায়ন সারসংক্ষেপ',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    lang.tr('Details', 'বিস্তারিত'),
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${lang.tr('Casual Leave (CL)', 'নৈমিত্তিক ছুটি (CL)')}: ${BnFormatters.number(casualUsed, isBn: isBn)} ${lang.tr('used', 'দিন ব্যবহৃত')}',
                  ),
                  Text(
                    '${lang.tr('Left', 'বাকি')} ${BnFormatters.number(remaining, isBn: isBn)}/${BnFormatters.number(casualLimit, isBn: isBn)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: accent,
                  backgroundColor: accent.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${lang.tr('Earned Leave', 'অর্জিত ছুটি জমা')}: ${BnFormatters.number(earnedDays, isBn: isBn)} ${lang.tr('days', 'দিন')}',
                  ),
                  Text(
                    '${lang.tr('Encashment', 'নগদায়ন')}: ${BnFormatters.taka(encashmentAmount, isBn: isBn)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Jan2028SalaryPreviewCard extends StatelessWidget {
  const _Jan2028SalaryPreviewCard({
    required this.jan2028Slip,
    required this.postingArea,
    required this.lang,
    required this.isBn,
    required this.accent,
    required this.onTap,
  });

  final MonthlyPayslip jan2028Slip;
  final String postingArea;
  final LanguageController lang;
  final bool isBn;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                          lang.tr(
                            'Jan 2028 Full Pay Scale Preview',
                            'জানুয়ারি ২০২৮ পূর্ণাঙ্গ বেতন প্রিভিউ',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$postingArea • ${lang.tr('iBAS++ 2026 Full Rollout', 'iBAS++ পূর্ণ স্কেল ও ভাতাদি')}',
                          style: TextStyle(
                            fontSize: 12,
                            color: onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      BnFormatters.taka(jan2028Slip.grossSalary, isBn: isBn),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MiniBadge(
                    label:
                        '${lang.tr('Basic', 'মূল')}: ${BnFormatters.taka(jan2028Slip.basicSalary, isBn: isBn)}',
                    color: accent,
                  ),
                  _MiniBadge(
                    label:
                        '${lang.tr('HRA', 'বাড়িভাড়া')} ${BnFormatters.number(jan2028Slip.houseRentPercent, isBn: isBn)}%: ${BnFormatters.taka(jan2028Slip.houseRentAllowance, isBn: isBn)}',
                    color: AppTheme.infoBlue,
                  ),
                  _MiniBadge(
                    label:
                        '${lang.tr('Medical', 'চিকিৎসা')}: ${BnFormatters.taka(jan2028Slip.medicalAllowance, isBn: isBn)}',
                    color: Colors.teal.shade700,
                  ),
                  if (jan2028Slip.mobileAllowance > 0)
                    _MiniBadge(
                      label:
                          '${lang.tr('Mobile', 'মোবাইল')}: ${BnFormatters.taka(jan2028Slip.mobileAllowance, isBn: isBn)}',
                      color: AppTheme.accentGold,
                    ),
                  if (jan2028Slip.educationAllowance > 0)
                    _MiniBadge(
                      label:
                          '${lang.tr('Edu', 'শিক্ষা')}: ${BnFormatters.taka(jan2028Slip.educationAllowance, isBn: isBn)}',
                      color: Colors.purple.shade600,
                    ),
                  if (jan2028Slip.tiffinAllowance > 0)
                    _MiniBadge(
                      label:
                          '${lang.tr('Tiffin', 'টিফিন')}: ${BnFormatters.taka(jan2028Slip.tiffinAllowance, isBn: isBn)}',
                      color: Colors.indigo.shade600,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
