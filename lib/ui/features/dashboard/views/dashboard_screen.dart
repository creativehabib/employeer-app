import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/domain/models/reminder_item.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/career_progress_card.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/community_dashboard_card.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/dashboard_header.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/dashboard_section_header.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/prayer_times_dashboard_card.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/quick_actions_section.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/salary_overview_card.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/service_milestone_card.dart';
import 'package:employeer_app/ui/features/tools/views/employee_extra_tools.dart';
import 'package:employeer_app/ui/features/tools/views/tools_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
    required this.themeController,
    required this.onOpenProfile,
    required this.onOpenSettings,
    required this.onSignOut,
    required this.onNavigateTab,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;
  final ThemeController themeController;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onSignOut;
  final ValueChanged<int> onNavigateTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _showUpdateDialog(BuildContext context, AppUpdateInfo info) {
    showAppUpdateDialog(
      context,
      info: info,
      lang: widget.languageController,
      isAdminPreview: widget.viewModel.profile.isAdmin,
    );
  }

  void _openNotificationsSheet(
    BuildContext context,
    List<ReminderItem> reminders,
    AppUpdateInfo? updateInfo,
  ) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final preset = widget.themeController.colorPreset;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              lang.tr('Notifications & Alerts', 'নোটিফিকেশন ও সতর্কতা'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (updateInfo != null && updateInfo.isUpdateAvailable) ...[
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: AppTheme.warningAmber.withValues(alpha: 0.12),
                leading: const Icon(
                  Icons.system_update_rounded,
                  color: Color(0xFFB45309),
                ),
                title: Text(
                  '${updateInfo.titleBn} (v${updateInfo.latestVersion})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(updateInfo.releaseNotesBn),
                trailing: FilledButton.tonal(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _showUpdateDialog(context, updateInfo);
                  },
                  child: Text(lang.tr('Update', 'আপডেট')),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (reminders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  lang.tr(
                    'No pending alerts or reminders right now.',
                    'এই মুহূর্তে কোনো নতুন নোটিফিকেশন বা রিমাইন্ডার নেই।',
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final r in reminders)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: preset.primary.withValues(alpha: 0.12),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: preset.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    r.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${BnFormatters.date(r.dueDate, isBn: bn)} • ${r.description}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(sheetCtx);
                widget.onNavigateTab(3);
              },
              child: Text(
                lang.tr(
                  'Open All Reminders & Tools',
                  'সব রিমাইন্ডার ও টুলস দেখুন',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.viewModel,
        widget.languageController,
        widget.themeController,
      ]),
      builder: (context, _) {
        final lang = widget.languageController;
        final bn = lang.isBn;
        final preset = widget.themeController.colorPreset;
        final p = widget.viewModel.profile;
        final currentSlip = widget.viewModel.payslip(
          forNextMonth: false,
          isBn: bn,
        );
        final nextSlip = widget.viewModel.payslip(forNextMonth: true, isBn: bn);
        final rec = widget.viewModel.recreationLeave;
        final ret = widget.viewModel.retirementTimeline;
        final inc = widget.viewModel.nextIncrement;
        final service = widget.viewModel.serviceDuration;
        final upcomingReminders = widget.viewModel
            .remindersFor(isBn: bn)
            .where((r) => !r.isCompleted)
            .take(3)
            .toList();
        final updateInfo = widget.viewModel.appUpdateInfo;

        final totalCareerDays = ret.finalRetirementDate
            .difference(p.joiningDate)
            .inDays;
        final careerProgress = totalCareerDays > 0
            ? (service.totalDays / totalCareerDays).clamp(0.0, 1.0)
            : 0.0;

        // Projected pension calculation based on existing service & retirement policy
        final projectedFinalBasic = ServiceCalculator.effectiveBasicSalary(
          p,
          now: ret.finalRetirementDate,
        );
        final projectedServiceYears = ServiceCalculator.diffBetween(
          p.joiningDate,
          ret.finalRetirementDate,
        ).years;
        final pensionEst = ServiceCalculator.estimatePension(
          finalBasic: projectedFinalBasic,
          serviceYears: projectedServiceYears,
        );
        final recreationCycles =
            ServiceCalculator.calculateUpcomingRecreationCycles(p);

        return RefreshIndicator(
          onRefresh: widget.viewModel.loadWorkspace,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    12,
                    AppTheme.screenPadding,
                    28,
                  ),
                  children: [
                    if (updateInfo != null && updateInfo.isUpdateAvailable) ...[
                      _AppUpdateBanner(
                        info: updateInfo,
                        lang: lang,
                        onTap: () => _showUpdateDialog(context, updateInfo),
                      ),
                      const SizedBox(height: 14),
                    ],
                    DashboardHeader(
                      fullName: p.fullName,
                      photoBase64: p.photoBase64,
                      designation: p.designation,
                      organization:
                          '${p.organizationName} • ${p.organizationType.label(bn)}',
                      isVerified: p.isEmailVerified,
                      isAdmin: p.isAdmin,
                      notificationCount: upcomingReminders.length,
                      hasAppUpdate: widget.viewModel.hasAppUpdate,
                      languageController: lang,
                      preset: preset,
                      onEditProfile: widget.onOpenProfile,
                      onOpenSettings: widget.onOpenSettings,
                      onOpenNotifications: () => _openNotificationsSheet(
                        context,
                        upcomingReminders,
                        updateInfo,
                      ),
                      onSignOut: widget.onSignOut,
                    ),
                    const SizedBox(height: 16),
                    SalaryOverviewCard(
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
                      onTapPayslip: () => widget.onNavigateTab(1),
                    ),
                    const SizedBox(height: 18),
                    QuickActionsSection(
                      lang: lang,
                      preset: preset,
                      onPayslip: () => widget.onNavigateTab(1),
                      onLeave: () => widget.onNavigateTab(2),
                      onSalaryCalculator: () => openTaxAndGpfSheet(
                        context: context,
                        viewModel: widget.viewModel,
                        lang: lang,
                      ),
                      onPayScale: () => openPayScaleExplorerSheet(
                        context: context,
                        lang: lang,
                      ),
                      onHolidays: () => openGovtHolidaySheet(
                        context: context,
                        viewModel: widget.viewModel,
                        lang: lang,
                      ),
                    ),
                    const SizedBox(height: 14),
                    PrayerTimesDashboardCard(lang: lang),
                    const SizedBox(height: 10),
                    CommunityDashboardCard(myProfile: p, lang: lang),
                    const SizedBox(height: AppTheme.sectionGap),
                    DashboardSectionHeader(
                      title: lang.tr('Career Progress', 'চাকরি জীবনের অগ্রগতি'),
                      accentColor: preset.primary,
                    ),
                    const SizedBox(height: 12),
                    CareerProgressCard(
                      progress: careerProgress,
                      retirementAge: p.retirementAge,
                      completedText: BnFormatters.duration(service, isBn: bn),
                      remainingText: BnFormatters.duration(
                        ret.remainingDuration,
                        isBn: bn,
                      ),
                      retirementDateText: BnFormatters.date(
                        ret.finalRetirementDate,
                        isBn: bn,
                      ),
                      isInPrl: ret.isInPrl,
                      isRetired: ret.isRetired,
                      lang: lang,
                      isBn: bn,
                      accent: preset.primary,
                    ),
                    const SizedBox(height: AppTheme.sectionGap),
                    DashboardSectionHeader(
                      title: lang.tr(
                        'Service Milestones & Calculations',
                        'চাকরির মূল সময়রেখা ও হিসাব',
                      ),
                      accentColor: preset.primary,
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final textScale = MediaQuery.textScalerOf(
                          context,
                        ).scale(1);
                        final useTwoColumns =
                            constraints.maxWidth >= 340 && textScale <= 1.25;

                        final cards = [
                          ServiceMilestoneCard(
                            title: lang.tr(
                              'Total Service Length',
                              'মোট চাকরিকাল',
                            ),
                            value: BnFormatters.duration(service, isBn: bn),
                            subtitle:
                                '${lang.tr('Joined', 'যোগদান')}: ${BnFormatters.date(p.joiningDate, isBn: bn)}',
                            icon: Icons.timeline_rounded,
                            accentColor: preset.primary,
                            iconBgColor: AppTheme.mintAccent,
                            onTap: widget.onOpenProfile,
                          ),
                          ServiceMilestoneCard(
                            title: lang.tr(
                              'Next Recreation Leave',
                              'পরবর্তী শ্রান্তি বিনোদন',
                            ),
                            value: BnFormatters.date(
                              rec.nextEligibleDate,
                              isBn: bn,
                            ),
                            badgeText: rec.isCurrentlyDue
                                ? lang.tr('Due Now', 'প্রাপ্য হয়েছে')
                                : '${BnFormatters.number(recreationCycles.remainingCount, isBn: bn)} ${lang.tr('Left', 'টি বাকি')}',
                            badgeColor: rec.isCurrentlyDue
                                ? AppTheme.successGreen
                                : const Color(0xFFB45309),
                            subtitle: rec.isCurrentlyDue
                                ? lang.tr(
                                    'Eligible now! Tap for all dates',
                                    'আবেদনের সময় হয়েছে! সব তারিখ দেখুন',
                                  )
                                : lang.tr(
                                    '${rec.daysRemaining} days • Tap for full list',
                                    'বাকি ${BnFormatters.number(rec.daysRemaining)} দিন • সব তারিখ দেখুন',
                                  ),
                            icon: Icons.beach_access_outlined,
                            accentColor: const Color(0xFFB45309),
                            iconBgColor: const Color(0xFFFEF3C7),
                            onTap: () => openRecreationScheduleSheet(
                              context: context,
                              profile: p,
                              lang: lang,
                              leaves: widget.viewModel.leaves,
                            ),
                          ),
                          ServiceMilestoneCard(
                            title: lang.tr(
                              'Next Salary Increment',
                              'পরবর্তী বেতন বৃদ্ধি',
                            ),
                            value: BnFormatters.taka(inc.nextBasic, isBn: bn),
                            badgeText: inc.incrementAmount > 0
                                ? '+${BnFormatters.taka(inc.incrementAmount, isBn: bn)}'
                                : null,
                            subtitle:
                                inc.phase3Base2027 != null &&
                                    inc.july2027WithIncrement != null
                                ? '${inc.gradeTitle(bn)} • ${BnFormatters.date(inc.nextIncrementDate, isBn: bn)}\n'
                                      '${lang.tr('Jul 2027', '১ জুলাই ২৭')}: ${BnFormatters.taka(inc.phase3Base2027!, isBn: bn)} → ${BnFormatters.taka(inc.july2027WithIncrement!, isBn: bn)}'
                                : '${inc.gradeTitle(bn)} • ${BnFormatters.date(inc.nextIncrementDate, isBn: bn)}',
                            icon: Icons.trending_up_rounded,
                            accentColor: AppTheme.infoBlue,
                            iconBgColor: const Color(0xFFE3EEFD),
                            onTap: () => widget.onNavigateTab(1),
                          ),
                          ServiceMilestoneCard(
                            title: lang.tr(
                              'Retirement Countdown',
                              'অবসর কাউন্টডাউন',
                            ),
                            value: BnFormatters.duration(
                              ret.remainingDuration,
                              isBn: bn,
                            ),
                            badgeText:
                                '${BnFormatters.number(p.retirementAge, isBn: bn)} ${lang.tr('yrs', 'বছর')}',
                            subtitle:
                                '${lang.tr('PRL', 'পিআরএল')}: ${BnFormatters.date(ret.prlStartDate, isBn: bn)}\n'
                                '${lang.tr('Retire', 'অবসর')}: ${BnFormatters.date(ret.finalRetirementDate, isBn: bn)}',
                            icon: Icons.hourglass_bottom_rounded,
                            accentColor: AppTheme.lavenderAccent,
                            iconBgColor: const Color(0xFFEDE9FE),
                            onTap: widget.onOpenProfile,
                          ),
                        ];

                        if (!useTwoColumns) {
                          return Column(
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                cards[i],
                                if (i < cards.length - 1)
                                  const SizedBox(height: AppTheme.cardGap),
                              ],
                            ],
                          );
                        }

                        return Column(
                          children: [
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: cards[0]),
                                  const SizedBox(width: AppTheme.cardGap),
                                  Expanded(child: cards[1]),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppTheme.cardGap),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: cards[2]),
                                  const SizedBox(width: AppTheme.cardGap),
                                  Expanded(child: cards[3]),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppTheme.cardGap),
                    _PensionInfoCard(
                      monthlyPension: pensionEst.monthlyPension,
                      gratuityLumpSum: pensionEst.gratuityLumpSum,
                      qualifyingYears: projectedServiceYears.clamp(5, 25),
                      isPrivate: p.organizationType == OrganizationType.private,
                      lang: lang,
                      isBn: bn,
                      accent: preset.primary,
                      onTap: () => openPensionEstimatorSheet(
                        context: context,
                        viewModel: widget.viewModel,
                        lang: lang,
                      ),
                    ),
                    if (p.organizationType != OrganizationType.private &&
                        p.payGrade > 0) ...[
                      const SizedBox(height: AppTheme.cardGap),
                      _Jan2028SalaryPreviewCard(
                        jan2028Slip: widget.viewModel.jan2028Payslip(isBn: bn),
                        postingArea: p.postingArea.label(bn),
                        lang: lang,
                        isBn: bn,
                        accent: preset.primary,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                    ],
                    const SizedBox(height: AppTheme.cardGap),
                    _LeaveSummaryCard(
                      casualUsed: widget.viewModel.casualLeaveUsedThisYear,
                      casualLimit: p.casualLeaveLimit,
                      earnedDays: widget.viewModel.earnedLeaveRemaining,
                      encashmentAmount:
                          widget.viewModel.earnedLeaveEncashmentValue,
                      lang: lang,
                      isBn: bn,
                      accent: preset.primary,
                      onTap: () => widget.onNavigateTab(2),
                    ),
                    const SizedBox(height: AppTheme.sectionGap),
                    DashboardSectionHeader(
                      title: lang.tr('Upcoming Reminders', 'আসন্ন রিমাইন্ডার'),
                      accentColor: preset.primary,
                      trailing: TextButton(
                        onPressed: () => widget.onNavigateTab(3),
                        child: Text(lang.tr('View All', 'সব দেখুন')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (upcomingReminders.isEmpty)
                      Container(
                        decoration: AppTheme.cardDecoration(
                          context,
                          radius: 18,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          lang.tr(
                            'All upcoming reminders are cleared.',
                            'কোনো বকেয়া রিমাইন্ডার বাকি নেই।',
                          ),
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      )
                    else
                      for (final reminder in upcomingReminders)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: AppTheme.cardDecoration(
                            context,
                            radius: 18,
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color:
                                    preset == AppColorPreset.emerald &&
                                        Theme.of(context).brightness ==
                                            Brightness.light
                                    ? AppTheme.mintAccent
                                    : preset.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.notifications_active_outlined,
                                color: preset.primary,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              reminder.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              '${BnFormatters.date(reminder.dueDate, isBn: bn)} • ${reminder.description}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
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
        color: const Color(0xFF9A650B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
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

class _PensionInfoCard extends StatelessWidget {
  const _PensionInfoCard({
    required this.monthlyPension,
    required this.gratuityLumpSum,
    required this.qualifyingYears,
    required this.isPrivate,
    required this.lang,
    required this.isBn,
    required this.accent,
    required this.onTap,
  });

  final double monthlyPension;
  final double gratuityLumpSum;
  final int qualifyingYears;
  final bool isPrivate;
  final LanguageController lang;
  final bool isBn;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.inkDark;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.warningAmber.withValues(
                          alpha: isDark ? 0.18 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_outlined,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr(
                              'Pension & Gratuity Estimate',
                              'সম্ভাব্য পেনশন ও গ্র্যাচুইটি',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: primaryText,
                            ),
                          ),
                          Text(
                            isPrivate
                                ? lang.tr(
                                    'Based on standard benefit estimator • Tap to adjust',
                                    'আনুমানিক অবসর সুবিধা হিসাব • ক্যালকুলেটরে দেখুন',
                                  )
                                : '${BnFormatters.number(qualifyingYears, isBn: isBn)} ${lang.tr('yrs qualifying service • Tap to adjust', 'বছর চাকরিকাল ভিত্তিক • এডিট করতে ট্যাপ করুন')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: secondaryText),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : AppTheme.surfaceBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.tr(
                                'Monthly Pension',
                                'সম্ভাব্য মাসিক পেনশন',
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              BnFormatters.taka(monthlyPension, isBn: isBn),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: isDark ? Colors.white12 : AppTheme.borderSubtle,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.tr('Gratuity Lump Sum', 'এককালীন আনুতোষিক'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                BnFormatters.taka(gratuityLumpSum, isBn: isBn),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = casualLimit > 0
        ? (casualUsed / casualLimit).clamp(0.0, 1.0)
        : 0.0;
    final remaining = (casualLimit - casualUsed).clamp(0, casualLimit);

    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 20),
      child: Material(
        color: Colors.transparent,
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
                      child: Text(
                        lang.tr(
                          'Leave & Encashment Overview',
                          'ছুটি ও নগদায়ন সারসংক্ষেপ',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    Text(
                      lang.tr('Details', 'বিস্তারিত'),
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${lang.tr('Casual Leave (CL)', 'নৈমিত্তিক ছুটি (CL)')}: ${BnFormatters.number(casualUsed, isBn: isBn)} ${lang.tr('used', 'দিন ব্যবহৃত')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      '${lang.tr('Left', 'বাকি')} ${BnFormatters.number(remaining, isBn: isBn)}/${BnFormatters.number(casualLimit, isBn: isBn)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    color: accent,
                    backgroundColor: isDark
                        ? accent.withValues(alpha: 0.2)
                        : AppTheme.mintAccent,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${lang.tr('Earned Leave', 'অর্জিত ছুটি জমা')}: ${BnFormatters.number(earnedDays, isBn: isBn)} ${lang.tr('days', 'দিন')}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      '${lang.tr('Encashment', 'নগদায়ন')}: ${BnFormatters.taka(encashmentAmount, isBn: isBn)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accent,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 20),
      child: Material(
        color: Colors.transparent,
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
                              fontWeight: FontWeight.w700,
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
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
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
                        color: const Color(0xFFB45309),
                      ),
                    if (jan2028Slip.educationAllowance > 0)
                      _MiniBadge(
                        label:
                            '${lang.tr('Edu', 'শিক্ষা')}: ${BnFormatters.taka(jan2028Slip.educationAllowance, isBn: isBn)}',
                        color: AppTheme.lavenderAccent,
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
