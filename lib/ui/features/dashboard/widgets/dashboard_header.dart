import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.fullName,
    this.photoBase64,
    required this.designation,
    required this.organization,
    required this.isVerified,
    required this.isAdmin,
    required this.notificationCount,
    required this.hasAppUpdate,
    required this.languageController,
    required this.preset,
    required this.onEditProfile,
    required this.onOpenSettings,
    required this.onOpenNotifications,
    required this.onSignOut,
  });

  final String fullName;
  final String? photoBase64;
  final String designation;
  final String organization;
  final bool isVerified;
  final bool isAdmin;
  final int notificationCount;
  final bool hasAppUpdate;
  final LanguageController languageController;
  final AppColorPreset preset;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenNotifications;
  final VoidCallback onSignOut;

  String _greetingText(LanguageController lang) {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return lang.tr('Good Morning', 'শুভ সকাল');
    }
    if (hour >= 12 && hour < 17) {
      return lang.tr('Good Afternoon', 'শুভ দুপুর');
    }
    if (hour >= 17 && hour < 21) {
      return lang.tr('Good Evening', 'শুভ সন্ধ্যা');
    }
    return lang.tr('Good Night', 'শুভ রাত্রি');
  }

  @override
  Widget build(BuildContext context) {
    final lang = languageController;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final muted = tokens.textSecondary;
    final showBadge = hasAppUpdate || notificationCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greetingText(lang),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.primary,
                                letterSpacing: 0.1,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                lang.tr(
                                  'Employee Dashboard',
                                  'চাকরিজীবী ড্যাশবোর্ড',
                                ),
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.56,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              tooltip: lang.tr('Notifications', 'নোটিফিকেশন'),
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(
                                backgroundColor: tokens.surface,
                                side: BorderSide(color: tokens.border),
                              ),
                              onPressed: onOpenNotifications,
                              icon: Icon(
                                Icons.notifications_outlined,
                                size: 19,
                                color: muted,
                              ),
                            ),
                            if (showBadge)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: hasAppUpdate
                                        ? tokens.error
                                        : tokens.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: tokens.surface,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 5),
                        LanguageToggleButton(
                          controller: lang,
                          onLightBackground: !isDark,
                        ),
                        const SizedBox(width: 2),
                        IconButton(
                          tooltip: lang.tr('Settings', 'সেটিংস'),
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: onOpenSettings,
                          icon: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: muted,
                          ),
                        ),
                        const SizedBox(width: 2),
                        PopupMenuButton<String>(
                          tooltip: lang.tr('Profile Menu', 'প্রোফাইল মেনু'),
                          padding: EdgeInsets.zero,
                          offset: const Offset(0, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                onEditProfile();
                              case 'settings':
                                onOpenSettings();
                              case 'logout':
                                onSignOut();
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem<String>(
                              enabled: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  if (designation.trim().isNotEmpty)
                                    Text(
                                      designation,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: cs.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    lang.tr('Edit Profile', 'প্রোফাইল এডিট'),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'settings',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.settings_outlined,
                                    size: 18,
                                    color: cs.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(lang.tr('Settings', 'সেটিংস')),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'logout',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.logout_rounded,
                                    size: 18,
                                    color: AppTheme.dangerRed,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    lang.tr('Sign Out', 'লগআউট'),
                                    style: const TextStyle(
                                      color: AppTheme.dangerRed,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.primary.withValues(alpha: 0.45),
                                width: 1.6,
                              ),
                            ),
                            child: ProfileAvatar(
                              fullName: fullName,
                              photoBase64: photoBase64,
                              radius: 16,
                              backgroundColor: tokens.softTint,
                              foregroundColor: tokens.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        EmployeeProfileSection(
          fullName: fullName,
          photoBase64: photoBase64,
          designation: designation,
          organization: organization,
          isVerified: isVerified,
          isAdmin: isAdmin,
          lang: lang,
          preset: preset,
          onEdit: onEditProfile,
        ),
      ],
    );
  }
}

class EmployeeProfileSection extends StatelessWidget {
  const EmployeeProfileSection({
    super.key,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 46,
                  decoration: BoxDecoration(
                    color: preset.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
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
                              fullName,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppTheme.inkDark,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 5),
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
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.warningAmber.withValues(
                                  alpha: isDark ? 0.22 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppTheme.warningAmber.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.shield_outlined,
                                    size: 11,
                                    color: Color(0xFFB45309),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    lang.tr('Admin', 'অ্যাডমিন'),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        designation,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : AppTheme.inkDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        organization,
                        style: TextStyle(fontSize: 12, color: secondaryColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: preset == AppColorPreset.emerald && !isDark
                        ? AppTheme.mintAccent
                        : preset.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: preset.primary,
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
