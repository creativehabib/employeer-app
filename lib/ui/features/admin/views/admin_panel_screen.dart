import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({
    super.key,
    required this.viewModel,
    required this.languageController,
  });

  final EmployeeViewModel viewModel;
  final LanguageController languageController;

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  String _searchQuery = '';
  OrganizationType? _orgFilter;

  Future<void> _showPublishUpdateDialog() async {
    final lang = widget.languageController;
    final current = widget.viewModel.appUpdateInfo;
    final verCtrl = TextEditingController(
      text: current?.latestVersion ?? AppUpdateInfo.currentAppVersion,
    );
    final nextSuggestedBuild =
        ((current?.latestBuild ?? AppUpdateInfo.currentAppBuild) + 1)
            .clamp(2, 999999);
    final buildCtrl = TextEditingController(text: '$nextSuggestedBuild');
    final titleCtrl = TextEditingController(
      text: current?.titleBn ??
          lang.tr('New App Update Available', 'নতুন অ্যাপ আপডেট এসেছে'),
    );
    final notesCtrl = TextEditingController(
      text: current?.releaseNotesBn ??
          lang.tr(
            'Performance improvements & new tools added.',
            'নতুন ফিচার ও পারফরম্যান্স উন্নতি যুক্ত করা হয়েছে।',
          ),
    );
    final urlCtrl = TextEditingController(
      text: current?.updateUrl ?? '',
    );
    var isForce = current?.isForceUpdate ?? false;

    final published = await showDialog<AppUpdateInfo>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(
            lang.tr('Publish App Update Notification', 'অ্যাপ আপডেট নোটিফিকেশন প্রকাশ'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: verCtrl,
                        decoration: InputDecoration(
                          labelText: lang.tr('Version (e.g. 1.1.0)', 'ভার্সন'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: buildCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: lang.tr('Build #', 'বিল্ড নম্বর'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: lang.tr('Notification Title', 'নোটিফিকেশন শিরোনাম'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: lang.tr('Release Notes', 'আপডেট বিবরণ'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Direct APK URL (Firebase Storage / Hosting)',
                      'ডিরেক্ট APK ডাউনলোড লিংক (Firebase Storage / Hosting)',
                    ),
                    hintText: 'https://firebasestorage.googleapis.com/.../app-release.apk',
                    helperText: lang.tr(
                      'Upload release APK to Firebase Storage/Hosting & paste link here.',
                      'Play Store ছাড়া আপডেট দিতে Firebase Storage-এ APK তুলে লিংক দিন।',
                    ),
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isForce,
                  title: Text(lang.tr('Mandatory Update', 'বাধ্যতামূলক আপডেট')),
                  subtitle: Text(
                    lang.tr(
                      'Users must update before dismissing',
                      'অন থাকলে ইউজার আপডেট না করে ব্যবহার করতে পারবে না',
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: (v) => setModalState(() => isForce = v),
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
                final version = verCtrl.text.trim();
                final build = int.tryParse(buildCtrl.text.trim()) ?? 2;
                if (version.isEmpty) return;
                Navigator.pop(
                  context,
                  AppUpdateInfo(
                    latestVersion: version,
                    latestBuild: build,
                    titleBn: titleCtrl.text.trim(),
                    releaseNotesBn: notesCtrl.text.trim(),
                    updateUrl: urlCtrl.text.trim(),
                    isForceUpdate: isForce,
                    updatedAt: DateTime.now(),
                  ),
                );
              },
              child: Text(lang.tr('Publish', 'প্রকাশ করুন')),
            ),
          ],
        ),
      ),
    );

    if (published != null) {
      final result = await widget.viewModel.publishAppUpdate(published);
      if (mounted) {
        final msg = result.cloudError != null
            ? lang.tr(
                'Saved locally only — Firestore sync failed: ${result.cloudError}',
                'লোকালি সেভ হয়েছে, কিন্তু Firebase-এ সেভ হয়নি: ${result.cloudError}',
              )
            : lang.tr(
                'Update v${published.latestVersion}${published.isForceUpdate ? ' (Mandatory)' : ''} published!',
                'v${published.latestVersion}${published.isForceUpdate ? ' (বাধ্যতামূলক)' : ''} আপডেট নোটিফিকেশন প্রকাশিত হয়েছে!',
              );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            content: Text(msg),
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
        final lang = widget.languageController;
        final bn = lang.isBn;
        final employees = widget.viewModel.allEmployees;
        final filtered = employees.where((e) {
          final matchesOrg =
              _orgFilter == null || e.organizationType == _orgFilter;
          final q = _searchQuery.trim().toLowerCase();
          final matchesQuery = q.isEmpty ||
              e.fullName.toLowerCase().contains(q) ||
              e.email.toLowerCase().contains(q) ||
              e.organizationName.toLowerCase().contains(q) ||
              e.designation.toLowerCase().contains(q);
          return matchesOrg && matchesQuery;
        }).toList();

        final verifiedCount = employees.where((e) => e.isEmailVerified).length;
        final activeCount = employees.where((e) => e.isActive).length;
        final totalBasicPayroll = employees.fold<double>(
          0,
          (sum, e) => sum + e.basicSalary,
        );

        return RefreshIndicator(
          onRefresh: widget.viewModel.refreshAdminDirectory,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr('Admin Control Panel', 'অ্যাডমিন কন্ট্রোল প্যানেল'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    tooltip: lang.tr('Refresh', 'রিফ্রেশ'),
                    onPressed: widget.viewModel.refreshAdminDirectory,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Total Users', 'মোট নিবন্ধিত'),
                      value: BnFormatters.number(employees.length, isBn: bn),
                      color: AppTheme.primaryEmerald,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Verified', 'ভেরিফাইড'),
                      value: BnFormatters.number(verifiedCount, isBn: bn),
                      color: AppTheme.infoBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Active', 'সক্রিয়'),
                      value: BnFormatters.number(activeCount, isBn: bn),
                      color: Colors.teal.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppTheme.accentGold,
                  ),
                  title: Text(
                    lang.tr('Total Basic Payroll', 'সকল চাকরিজীবীর মোট মূল বেতন'),
                  ),
                  trailing: Text(
                    BnFormatters.taka(totalBasicPayroll, isBn: bn),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF3D6),
                    child: Icon(
                      Icons.system_update_rounded,
                      color: AppTheme.accentGold,
                    ),
                  ),
                  title: Text(
                    lang.tr('App Update Notification', 'অ্যাপ আপডেট নোটিফিকেশন'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    widget.viewModel.appUpdateInfo == null
                        ? lang.tr(
                            'Current: v${AppUpdateInfo.currentAppVersion}',
                            'বর্তমান: v${AppUpdateInfo.currentAppVersion}',
                          )
                        : 'v${widget.viewModel.appUpdateInfo!.latestVersion} (Build ${widget.viewModel.appUpdateInfo!.latestBuild}) • ${widget.viewModel.appUpdateInfo!.isForceUpdate ? lang.tr('Mandatory', 'বাধ্যতামূলক') : lang.tr('Optional', 'ঐচ্ছিক')}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: _showPublishUpdateDialog,
                    child: Text(lang.tr('Publish', 'প্রকাশ')),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: InputDecoration(
                  hintText: lang.tr(
                    'Search by name, email, role, or organization...',
                    'নাম, ইমেইল, পদবি বা প্রতিষ্ঠান দিয়ে খুঁজুন...',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(lang.tr('All', 'সবাই')),
                      selected: _orgFilter == null,
                      onSelected: (_) => setState(() => _orgFilter = null),
                    ),
                    const SizedBox(width: 8),
                    for (final org in OrganizationType.values) ...[
                      FilterChip(
                        label: Text(org.label(bn)),
                        selected: _orgFilter == org,
                        onSelected: (_) => setState(() => _orgFilter = org),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        lang.tr(
                          'No matching employees found.',
                          'কোনো চাকরিজীবীর তথ্য পাওয়া যায়নি।',
                        ),
                      ),
                    ),
                  ),
                )
              else
                for (final emp in filtered)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: ProfileAvatar(
                        fullName: emp.fullName,
                        photoBase64: emp.photoBase64,
                        radius: 22,
                        backgroundColor: emp.isActive
                            ? AppTheme.primaryEmerald.withValues(alpha: 0.14)
                            : Colors.red.shade50,
                        foregroundColor: emp.isActive
                            ? AppTheme.primaryEmerald
                            : Colors.red.shade700,
                        fallbackIcon: emp.isAdmin
                            ? Icons.admin_panel_settings_rounded
                            : Icons.person_outline_rounded,
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              emp.fullName,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            emp.isEmailVerified
                                ? Icons.verified_rounded
                                : Icons.mark_email_unread_outlined,
                            size: 16,
                            color: emp.isEmailVerified
                                ? AppTheme.primaryEmerald
                                : Colors.orange,
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${emp.designation} • ${emp.organizationName}\n'
                        '${lang.tr('Basic', 'মূল বেতন')}: ${BnFormatters.taka(emp.basicSalary, isBn: bn)} • '
                        '${lang.tr('Retire', 'অবসর')}: ${BnFormatters.number(emp.retirementAge, isBn: bn)} ${lang.tr('yrs', 'বছর')}',
                      ),
                      isThreeLine: true,
                      trailing: emp.id == widget.viewModel.profile.id
                          ? Chip(label: Text(lang.tr('You', 'আপনি')))
                          : Switch(
                              value: emp.isActive,
                              onChanged: (_) =>
                                  widget.viewModel.toggleEmployeeActive(emp),
                            ),
                      onTap: () => _showEmployeeInspector(context, emp),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  void _showEmployeeInspector(BuildContext context, EmployeeProfile emp) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    var selectedRetireAge = emp.retirementAge;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final currentEmp = emp.copyWith(retirementAge: selectedRetireAge);
          final service = ServiceCalculator.diffBetween(
            currentEmp.joiningDate,
            DateTime.now(),
          );
          final rec = ServiceCalculator.calculateRecreationLeave(currentEmp);
          final ret = ServiceCalculator.calculateRetirement(currentEmp);
          final inc = ServiceCalculator.calculateNextIncrement(currentEmp);

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  currentEmp.fullName,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text('${currentEmp.designation} • ${currentEmp.organizationName}'),
                const Divider(height: 24),
                _detailRow(lang.tr('Email', 'ইমেইল'), currentEmp.email),
                _detailRow(
                  lang.tr('Email Verification', 'ইমেইল ভেরিফিকেশন'),
                  currentEmp.isEmailVerified
                      ? lang.tr('Verified', 'ভেরিফাইড')
                      : lang.tr('Pending', 'অপেক্ষমাণ'),
                ),
                _detailRow(
                  lang.tr('Joined', 'যোগদানের তারিখ'),
                  BnFormatters.date(currentEmp.joiningDate, isBn: bn),
                ),
                _detailRow(
                  lang.tr('Service Length', 'মোট চাকরিকাল'),
                  BnFormatters.duration(service, isBn: bn),
                ),
                _detailRow(
                  lang.tr('Basic Salary', 'মূল বেতন'),
                  BnFormatters.taka(currentEmp.basicSalary, isBn: bn),
                ),
                _detailRow(
                  lang.tr('Next Step Basic', 'পরবর্তী ইনক্রিমেন্ট বেসিক'),
                  BnFormatters.taka(inc.nextBasic, isBn: bn),
                ),
                _detailRow(
                  lang.tr('Next Recreation Leave', 'পরবর্তী শ্রান্তি বিনোদন'),
                  BnFormatters.date(rec.nextEligibleDate, isBn: bn),
                ),
                _detailRow(
                  lang.tr('PRL Starts', 'পিআরএল শুরু'),
                  BnFormatters.date(ret.prlStartDate, isBn: bn),
                ),
                _detailRow(
                  lang.tr('Final Retirement', 'চূড়ান্ত অবসর তারিখ'),
                  BnFormatters.date(ret.finalRetirementDate, isBn: bn),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: [59, 60, 65].contains(selectedRetireAge)
                      ? selectedRetireAge
                      : 59,
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Admin Override: Retirement Age',
                      'অ্যাডমিন সেটিং: অবসরের বয়স',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 59,
                      child: Text(lang.tr('59 Years', '৫৯ বছর')),
                    ),
                    DropdownMenuItem(
                      value: 60,
                      child: Text(lang.tr('60 Years', '৬০ বছর')),
                    ),
                    DropdownMenuItem(
                      value: 65,
                      child: Text(lang.tr('65 Years', '৬৫ বছর')),
                    ),
                  ],
                  onChanged: (val) async {
                    if (val == null) return;
                    setModalState(() => selectedRetireAge = val);
                    await widget.viewModel.adminUpdateEmployee(
                      emp.copyWith(retirementAge: val),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text(
                            lang.tr(
                              'Retirement age updated to $val years',
                              'অবসরের বয়স $val বছর আপডেট হয়েছে',
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.mutedSlate)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _AdminStatTile extends StatelessWidget {
  const _AdminStatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
