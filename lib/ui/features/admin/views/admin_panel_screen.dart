import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/admin/views/admin_holidays_screen.dart';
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
  bool _syncingCommunity = false;

  Future<void> _syncCommunityDirectory() async {
    final lang = widget.languageController;
    final tokens = context.tokens;
    setState(() => _syncingCommunity = true);
    final res = await CommunityService.syncAllFromEmployees(
      widget.viewModel.allEmployees,
    );
    if (!mounted) return;
    setState(() => _syncingCommunity = false);
    final hasError = res.cloudError != null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: hasError ? tokens.error : tokens.success,
          duration: const Duration(seconds: 4),
          content: Text(
            hasError
                ? lang.tr(
                    'Sync failed: ${res.cloudError}',
                    'সিঙ্ক ব্যর্থ হয়েছে: ${res.cloudError}',
                  )
                : lang.tr(
                    'Synced ${res.syncedCount} user(s) to Community Directory!',
                    '${res.syncedCount} জন ইউজার কমিউনিটি ডিরেক্টরিতে সিঙ্ক হয়েছে!',
                  ),
          ),
        ),
      );
  }

  String _bumpPatchVersion(String version) {
    final parts = version.split('.').map((e) => int.tryParse(e)).toList();
    if (parts.length == 3 && parts.every((e) => e != null)) {
      return '${parts[0]}.${parts[1]}.${parts[2]! + 1}';
    }
    return version;
  }

  int _computeAutoBuild({
    required String newVersion,
    required String baseVersion,
    required int anchorBuild,
  }) {
    final np = newVersion.trim().split('.').map(int.tryParse).toList();
    final bp = baseVersion.trim().split('.').map(int.tryParse).toList();
    if (np.length == 3 &&
        bp.length == 3 &&
        np.every((e) => e != null) &&
        bp.every((e) => e != null)) {
      final delta =
          ((np[0]! - bp[0]!) * 100) +
          ((np[1]! - bp[1]!) * 10) +
          (np[2]! - bp[2]!);
      if (delta > 0) {
        return anchorBuild + delta;
      }
    }
    return anchorBuild + 1;
  }

  Future<void> _showPublishUpdateDialog() async {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final current = widget.viewModel.appUpdateInfo;
    final formKey = GlobalKey<FormState>();

    final baseVersion =
        current?.latestVersion ?? AppUpdateInfo.currentAppVersion;
    final baseBuild = current?.latestBuild ?? AppUpdateInfo.currentAppBuild;
    final anchorBuild = baseBuild < AppUpdateInfo.currentAppBuild
        ? AppUpdateInfo.currentAppBuild
        : baseBuild;
    final initialVersion = current == null
        ? _bumpPatchVersion(baseVersion)
        : baseVersion;
    final verCtrl = TextEditingController(text: initialVersion);
    final nextSuggestedBuild = _computeAutoBuild(
      newVersion: initialVersion,
      baseVersion: baseVersion,
      anchorBuild: anchorBuild,
    ).clamp(2, 999999);
    final buildCtrl = TextEditingController(text: '$nextSuggestedBuild');
    var autoSyncBuild = true;
    final titleCtrl = TextEditingController(
      text:
          current?.titleBn ??
          lang.tr('New App Update Available', 'নতুন অ্যাপ আপডেট এসেছে'),
    );
    final notesCtrl = TextEditingController(
      text:
          current?.releaseNotesBn ??
          lang.tr(
            'Performance improvements & new tools added.',
            'নতুন ফিচার ও পারফরম্যান্স উন্নতি যুক্ত করা হয়েছে।',
          ),
    );
    final urlCtrl = TextEditingController(text: current?.updateUrl ?? '');
    var isForce = true;

    final published = await showModalBottomSheet<AppUpdateInfo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final cs = Theme.of(context).colorScheme;
          final primary = cs.primary;
          final candidateVer = verCtrl.text.trim();
          final candidateBuild = int.tryParse(buildCtrl.text.trim()) ?? 0;
          final candidatePreview = AppUpdateInfo(
            latestVersion: candidateVer,
            latestBuild: candidateBuild,
            titleBn: titleCtrl.text.trim(),
            releaseNotesBn: notesCtrl.text.trim(),
            updateUrl: urlCtrl.text.trim(),
            isForceUpdate: isForce,
          );
          final isNewer = candidatePreview.isUpdateAvailable;
          final statusColor = isNewer ? primary : AppTheme.accentGold;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.rocket_launch_rounded,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr(
                                  'Publish App Update',
                                  'অ্যাপ আপডেট প্রকাশ করুন',
                                ),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                lang.tr(
                                  'Installed: v${AppUpdateInfo.currentAppVersion} (Build ${AppUpdateInfo.currentAppBuild})',
                                  'বর্তমান অ্যাপ: v${AppUpdateInfo.currentAppVersion} (বিল্ড ${BnFormatters.number(AppUpdateInfo.currentAppBuild, isBn: bn)})',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isNewer
                                ? Icons.verified_rounded
                                : Icons.info_outline_rounded,
                            size: 18,
                            color: statusColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isNewer
                                  ? lang.tr(
                                      'Users on v${AppUpdateInfo.currentAppVersion} will receive this update prompt.',
                                      'v${AppUpdateInfo.currentAppVersion} ব্যবহারকারীরা এই নতুন আপডেট নোটিফিকেশন পাবেন।',
                                    )
                                  : lang.tr(
                                      'Version/Build must be higher than current build (${AppUpdateInfo.currentAppBuild}) to notify users.',
                                      'ইউজারদের কাছে আপডেট পৌঁছাতে বর্তমান বিল্ড (${BnFormatters.number(AppUpdateInfo.currentAppBuild, isBn: bn)}) থেকে বড় সংখ্যা দিন।',
                                    ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: verCtrl,
                            onChanged: (val) => setModalState(() {
                              if (autoSyncBuild) {
                                buildCtrl.text =
                                    '${_computeAutoBuild(newVersion: val, baseVersion: baseVersion, anchorBuild: anchorBuild)}';
                              }
                            }),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return lang.tr('Required', 'আবশ্যক');
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: lang.tr('Version', 'ভার্সন'),
                              hintText: '1.0.3',
                              prefixIcon: const Icon(
                                Icons.new_releases_outlined,
                              ),
                              suffixIcon: IconButton(
                                tooltip: lang.tr(
                                  'Bump version',
                                  'ভার্সন +০.০.১',
                                ),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                ),
                                onPressed: () => setModalState(() {
                                  verCtrl.text = _bumpPatchVersion(
                                    verCtrl.text.trim(),
                                  );
                                  if (autoSyncBuild) {
                                    buildCtrl.text =
                                        '${_computeAutoBuild(newVersion: verCtrl.text, baseVersion: baseVersion, anchorBuild: anchorBuild)}';
                                  }
                                }),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: buildCtrl,
                            readOnly: autoSyncBuild,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModalState(() {}),
                            validator: (v) {
                              final parsed = int.tryParse((v ?? '').trim());
                              if (parsed == null || parsed <= 0) {
                                return lang.tr('Invalid', 'সঠিক নয়');
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: autoSyncBuild
                                  ? lang.tr(
                                      'Build # (Auto)',
                                      'বিল্ড নম্বর (অটো)',
                                    )
                                  : lang.tr('Build #', 'বিল্ড নম্বর'),
                              hintText: '$nextSuggestedBuild',
                              prefixIcon: const Icon(
                                Icons.confirmation_number_outlined,
                              ),
                              suffixIcon: IconButton(
                                tooltip: autoSyncBuild
                                    ? lang.tr(
                                        'Edit manually',
                                        'ম্যানুয়ালি এডিট',
                                      )
                                    : lang.tr(
                                        'Auto-sync with version',
                                        'অটো সিঙ্ক চালু',
                                      ),
                                icon: Icon(
                                  autoSyncBuild
                                      ? Icons.auto_mode_rounded
                                      : Icons.edit_outlined,
                                ),
                                onPressed: () => setModalState(() {
                                  autoSyncBuild = !autoSyncBuild;
                                  if (autoSyncBuild) {
                                    buildCtrl.text =
                                        '${_computeAutoBuild(newVersion: verCtrl.text, baseVersion: baseVersion, anchorBuild: anchorBuild)}';
                                  }
                                }),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleCtrl,
                      onChanged: (_) => setModalState(() {}),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return lang.tr(
                            'Please enter a notification title',
                            'নোটিফিকেশন শিরোনাম লিখুন',
                          );
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: lang.tr(
                          'Notification Title',
                          'নোটিফিকেশন শিরোনাম',
                        ),
                        prefixIcon: const Icon(
                          Icons.notifications_active_outlined,
                        ),
                        suffixIcon: titleCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setModalState(titleCtrl.clear),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesCtrl,
                      maxLines: 3,
                      minLines: 2,
                      decoration: InputDecoration(
                        labelText: lang.tr(
                          'Release Notes / Changelog',
                          'আপডেট বিবরণ / পরিবর্তনের তালিকা',
                        ),
                        alignLabelWithHint: true,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 24),
                          child: Icon(Icons.notes_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: urlCtrl,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setModalState(() {}),
                      validator: (v) {
                        final trimmed = (v ?? '').trim();
                        if (trimmed.isNotEmpty &&
                            !trimmed.startsWith('http://') &&
                            !trimmed.startsWith('https://')) {
                          return lang.tr(
                            'URL must start with https:// or http://',
                            'লিংক অবশ্যই https:// বা http:// দিয়ে শুরু হতে হবে',
                          );
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: lang.tr(
                          'Direct APK Download URL',
                          'ডিরেক্ট APK ডাউনলোড লিংক',
                        ),
                        hintText:
                            'https://github.com/.../releases/download/v.../app-release.apk',
                        prefixIcon: const Icon(Icons.link_rounded),
                        suffixIcon: IconButton(
                          tooltip: lang.tr('Paste URL', 'লিংক পেস্ট করুন'),
                          icon: const Icon(Icons.content_paste_rounded),
                          onPressed: () async {
                            final clip = await Clipboard.getData('text/plain');
                            final text = clip?.text?.trim();
                            if (text != null && text.isNotEmpty) {
                              setModalState(() => urlCtrl.text = text);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        avatar: const Icon(
                          Icons.auto_fix_high_rounded,
                          size: 16,
                        ),
                        label: Text(
                          lang.tr(
                            'Use GitHub Release URL Template',
                            'GitHub Release লিংক টেমপ্লেট বসান',
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () {
                          final v = verCtrl.text.trim().isEmpty
                              ? AppUpdateInfo.currentAppVersion
                              : verCtrl.text.trim();
                          setModalState(() {
                            urlCtrl.text =
                                'https://github.com/creativehabib/employeer-app/releases/download/v$v/app-arm64-v8a-release.apk';
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color:
                          (isForce
                                  ? AppTheme.dangerRed
                                  : cs.surfaceContainerHighest)
                              .withValues(alpha: isForce ? 0.08 : 0.45),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color:
                              (isForce ? AppTheme.dangerRed : cs.outlineVariant)
                                  .withValues(alpha: isForce ? 0.35 : 0.6),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        secondary: Icon(
                          isForce
                              ? Icons.lock_clock_rounded
                              : Icons.notifications_none_rounded,
                          color: isForce
                              ? AppTheme.dangerRed
                              : cs.onSurfaceVariant,
                        ),
                        value: isForce,
                        title: Text(
                          lang.tr('Mandatory Update', 'বাধ্যতামূলক আপডেট'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          lang.tr(
                            'Users must update before using the app',
                            'চালু থাকলে আপডেট ছাড়া অ্যাপ ব্যবহার করা যাবে না',
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                        onChanged: (v) => setModalState(() => isForce = v),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              lang.tr('Cancel', 'বাতিল'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            icon: const Icon(Icons.publish_rounded, size: 18),
                            label: Text(
                              lang.tr('Publish Update', 'আপডেট প্রকাশ'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () {
                              if (!(formKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              final version = verCtrl.text.trim();
                              final build =
                                  int.tryParse(buildCtrl.text.trim()) ??
                                  nextSuggestedBuild;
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
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (published != null) {
      final result = await widget.viewModel.publishAppUpdate(published);
      if (mounted) {
        final msg = result.cloudError != null
            ? lang.tr(
                'Saved locally only — Firestore sync failed: ${result.cloudError}',
                'লোকালি সেভ হয়েছে, কিন্তু সার্ভারে সিঙ্ক হয়নি: ${result.cloudError}',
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
          final matchesQuery =
              q.isEmpty ||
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
        final tokens = context.tokens;

        return RefreshIndicator(
          onRefresh: widget.viewModel.refreshAdminDirectory,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              AppSectionHeader(
                title: lang.tr(
                  'Admin Control Panel',
                  'অ্যাডমিন কন্ট্রোল প্যানেল',
                ),
                icon: Icons.admin_panel_settings_outlined,
                trailing: IconButton.filledTonal(
                  tooltip: lang.tr('Refresh', 'রিফ্রেশ'),
                  onPressed: widget.viewModel.refreshAdminDirectory,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              if (widget.viewModel.directoryError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.errorSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: tokens.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: tokens.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.viewModel.directoryError!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: tokens.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.softTint,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: tokens.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: tokens.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lang.tr(
                            'New users appear automatically once they verify their email.',
                            'নতুন নিবন্ধিত ব্যবহারকারীরা ইমেইল ভেরিফিকেশন সম্পন্ন করলেই এখানে তালিকাভুক্ত হন।',
                          ),
                          style: TextStyle(fontSize: 12, color: tokens.deep),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Total Users', 'মোট নিবন্ধিত'),
                      value: BnFormatters.number(employees.length, isBn: bn),
                      color: tokens.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Verified', 'ভেরিফাইড'),
                      value: BnFormatters.number(verifiedCount, isBn: bn),
                      color: tokens.secondaryAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatTile(
                      label: lang.tr('Active', 'সক্রিয়'),
                      value: BnFormatters.number(activeCount, isBn: bn),
                      color: tokens.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: tokens.warningSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: tokens.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        lang.tr(
                          'Total Basic Payroll',
                          'সকল চাকরিজীবীর মোট মূল বেতন',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      BnFormatters.taka(totalBasicPayroll, isBn: bn),
                      style: AppTypography.amount(
                        context,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: tokens.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.warningSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        color: tokens.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr(
                              'App Update Notification',
                              'অ্যাপ আপডেট নোটিফিকেশন',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.viewModel.appUpdateInfo == null
                                ? lang.tr(
                                    'Current: v${AppUpdateInfo.currentAppVersion}',
                                    'বর্তমান: v${AppUpdateInfo.currentAppVersion}',
                                  )
                                : 'v${widget.viewModel.appUpdateInfo!.latestVersion} (Build ${widget.viewModel.appUpdateInfo!.latestBuild}) • ${widget.viewModel.appUpdateInfo!.isForceUpdate ? lang.tr('Mandatory', 'বাধ্যতামূলক') : lang.tr('Optional', 'ঐচ্ছিক')}',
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
                    FilledButton.tonal(
                      onPressed: _showPublishUpdateDialog,
                      child: Text(lang.tr('Publish', 'প্রকাশ')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.softTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.calendar_month_rounded,
                        color: tokens.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr(
                              'Govt Holiday Calendar',
                              'সরকারি ছুটির তালিকা',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lang.tr(
                              'Add & publish 2028+ holidays for all users',
                              'সবার জন্য ২০২৮+ সালের ছুটি যোগ ও প্রকাশ করুন',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AdminHolidaysScreen(languageController: lang),
                          ),
                        );
                      },
                      child: Text(lang.tr('Manage', 'পরিচালনা')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.secondaryAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.groups_rounded,
                        color: tokens.secondaryAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr(
                              'Community Directory',
                              'কমিউনিটি ডিরেক্টরি',
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lang.tr(
                              'Sync existing users to Community & Colleagues',
                              'আগের নিবন্ধিত ইউজারদের কমিউনিটিতে সিঙ্ক করুন',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: _syncingCommunity
                          ? null
                          : _syncCommunityDirectory,
                      child: _syncingCommunity
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(lang.tr('Sync', 'সিঙ্ক')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: InputDecoration(
                  hintText: lang.tr(
                    'Search by name, email, role, or organization...',
                    'নাম, ইমেইল, পদবি বা প্রতিষ্ঠান দিয়ে খুঁজুন...',
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: tokens.primary),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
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
                AppSurfaceCard(
                  child: AppEmptyState(
                    icon: Icons.person_search_rounded,
                    title: lang.tr(
                      'No matching employees found.',
                      'কোনো চাকরিজীবীর তথ্য পাওয়া যায়নি।',
                    ),
                  ),
                )
              else
                for (final emp in filtered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onTap: () => _showEmployeeInspector(context, emp),
                      child: Row(
                        children: [
                          ProfileAvatar(
                            fullName: emp.fullName,
                            photoBase64: emp.photoBase64,
                            radius: 22,
                            backgroundColor: emp.isActive
                                ? tokens.softTint
                                : tokens.errorSoft,
                            foregroundColor: emp.isActive
                                ? tokens.primary
                                : tokens.error,
                            fallbackIcon: emp.isAdmin
                                ? Icons.admin_panel_settings_rounded
                                : Icons.person_outline_rounded,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        emp.fullName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: tokens.textPrimary,
                                        ),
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
                                          ? tokens.success
                                          : tokens.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${emp.designation} • ${emp.organizationName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${lang.tr('Basic', 'মূল বেতন')}: ${BnFormatters.taka(emp.basicSalary, isBn: bn)} • '
                                  '${lang.tr('Retire', 'অবসর')}: ${BnFormatters.number(emp.retirementAge, isBn: bn)} ${lang.tr('yrs', 'বছর')}',
                                  style: AppTypography.tabular(
                                    TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (emp.id == widget.viewModel.profile.id)
                            Chip(label: Text(lang.tr('You', 'আপনি')))
                          else
                            Switch(
                              value: emp.isActive,
                              onChanged: (_) async {
                                if (emp.isActive) {
                                  final confirmed = await ConfirmationBottomSheet.show(
                                    context: context,
                                    title: lang.tr(
                                      'Deactivate Account?',
                                      'অ্যাকাউন্ট নিষ্ক্রিয় করবেন?',
                                    ),
                                    message: lang.tr(
                                      '${emp.fullName} will be blocked from signing in until reactivated by an Admin.',
                                      'অ্যাডমিন পুনরায় সক্রিয় না করা পর্যন্ত ${emp.fullName} অ্যাপে প্রবেশ করতে পারবেন না।',
                                    ),
                                    confirmLabel: lang.tr(
                                      'Deactivate',
                                      'নিষ্ক্রিয় করুন',
                                    ),
                                    cancelLabel: lang.tr('Cancel', 'বাতিল'),
                                  );
                                  if (!confirmed) return;
                                }
                                await widget.viewModel.toggleEmployeeActive(
                                  emp,
                                );
                              },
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
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${currentEmp.designation} • ${currentEmp.organizationName}',
                ),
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
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: tokens.textSecondary)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabular(
                TextStyle(
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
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
    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      child: Column(
        children: [
          Text(
            value,
            style: AppTypography.amount(
              context,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.tokens.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
