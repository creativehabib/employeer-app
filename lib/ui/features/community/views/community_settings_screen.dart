import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/chat_service.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/time_format_helper.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/features/auth/widgets/privacy_guarantee_dialog.dart';

/// WhatsApp-style Community & Privacy Settings screen giving users direct
/// control over visibility, time format, local chat storage, and policies.
class CommunitySettingsScreen extends StatefulWidget {
  const CommunitySettingsScreen({
    super.key,
    required this.myProfile,
    required this.languageController,
    required this.initialShowPhone,
    this.onShowPhoneChanged,
  });

  final EmployeeProfile myProfile;
  final LanguageController languageController;
  final bool initialShowPhone;
  final ValueChanged<bool>? onShowPhoneChanged;

  @override
  State<CommunitySettingsScreen> createState() =>
      _CommunitySettingsScreenState();
}

class _CommunitySettingsScreenState extends State<CommunitySettingsScreen> {
  static const Color _waEmerald = Color(0xFF00A884);

  late bool _showPhone;
  bool _use24Hour = TimeFormatHelper.use24HourDefault;
  bool _syncingPhone = false;

  @override
  void initState() {
    super.initState();
    _showPhone = widget.initialShowPhone;
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final use24 = await ChatService.loadUse24Hour();
    if (!mounted) return;
    setState(() {
      _use24Hour = use24;
      TimeFormatHelper.use24HourDefault = use24;
    });
  }

  Future<void> _toggleShowPhone(bool value) async {
    setState(() {
      _showPhone = value;
      _syncingPhone = true;
    });
    final res = await CommunityService.syncMyPublicProfile(
      widget.myProfile,
      showPhone: value,
    );
    if (!mounted) return;
    setState(() => _syncingPhone = false);
    widget.onShowPhoneChanged?.call(value);
    final lang = widget.languageController;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: res.cloudError != null
              ? context.tokens.error
              : _waEmerald,
          content: Text(
            res.cloudError != null
                ? lang.tr(
                    'Saved locally: ${res.cloudError}',
                    'লোকালি সেভ হয়েছে: ${res.cloudError}',
                  )
                : lang.tr(
                    'Privacy setting updated.',
                    'প্রাইভেসি সেটিংস আপডেট হয়েছে।',
                  ),
          ),
        ),
      );
  }

  Future<void> _toggle24Hour(bool value) async {
    setState(() {
      _use24Hour = value;
      TimeFormatHelper.use24HourDefault = value;
    });
    await ChatService.saveUse24Hour(value);
    if (!mounted) return;
    final lang = widget.languageController;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            value
                ? lang.tr(
                    'Time format set to 24-hour (e.g. 20:30).',
                    'সময় ফরম্যাট ২৪-ঘণ্টা (যেমন 20:30) করা হয়েছে।',
                  )
                : lang.tr(
                    'Time format set to 12-hour AM/PM (e.g. 8:30 PM).',
                    'সময় ফরম্যাট ১২-ঘণ্টা AM/PM (যেমন 8:30 PM) করা হয়েছে।',
                  ),
          ),
        ),
      );
  }

  Future<void> _confirmClearAllCache() async {
    final lang = widget.languageController;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.tr('Clear local chat cache?', 'লোকাল ক্যাশ মুছবেন?')),
        content: Text(
          lang.tr(
            'This removes cached messages stored on this phone to free up space. Your chats remain safe in your account.',
            'এটি এই ফোনে সেভ থাকা ক্যাশড মেসেজ পরিষ্কার করে জায়গা খালি করবে। আপনার মূল চ্যাট অ্যাকাউন্টে সুরক্ষিত থাকবে।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang.tr('Cancel', 'বাতিল')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.tokens.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(lang.tr('Clear', 'মুছুন')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final removed = await ChatService.clearAllLocalChatCaches();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            lang.tr(
              'Cleared local cache ($removed chats).',
              'লোকাল ক্যাশ পরিষ্কার করা হয়েছে ($removedটি চ্যাট)।',
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final tokens = context.tokens;
    final me = widget.myProfile;

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.surface,
        elevation: 0,
        title: Text(
          lang.tr('Community Settings', 'কমিউনিটি সেটিংস'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: ListView(
        children: [
          Container(
            color: tokens.surface,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                ProfileAvatar(
                  fullName: me.fullName,
                  photoBase64: me.photoBase64,
                  radius: 28,
                  backgroundColor: _waEmerald.withValues(alpha: 0.14),
                  foregroundColor: _waEmerald,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          me.designation,
                          me.organizationName,
                        ].where((s) => s.trim().isNotEmpty).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _SectionCard(
            title: lang.tr('Privacy & Security', 'প্রাইভেসি ও নিরাপত্তা'),
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.phone_locked_outlined,
                  color: _waEmerald,
                ),
                title: Text(
                  lang.tr('Show Phone Number', 'মোবাইল নম্বর দেখান'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  lang.tr(
                    'Only your name, designation & office show if turned off.',
                    'বন্ধ রাখলে অন্যরা শুধু আপনার নাম, পদবি ও অফিস দেখতে পাবেন।',
                  ),
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                value: _showPhone,
                onChanged: _syncingPhone ? null : _toggleShowPhone,
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: _waEmerald,
                ),
                title: Text(
                  lang.tr(
                    'Data Privacy Guarantee',
                    'তথ্য সুরক্ষা ও গোপনীয়তা নিশ্চয়তা',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  lang.tr(
                    'Salary, loans & personal records stay strictly private.',
                    'বেতন, লোন ও ব্যক্তিগত তথ্য সম্পূর্ণ গোপন ও নিরাপদ থাকে।',
                  ),
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => PrivacyGuaranteeDialog.show(
                  context,
                  languageController: lang,
                  requireAccept: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _SectionCard(
            title: lang.tr('Chats & Display', 'চ্যাট ও সময়'),
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.schedule_rounded,
                  color: _waEmerald,
                ),
                title: Text(
                  lang.tr('24-hour time format', '২৪-ঘণ্টা সময় ফরম্যাট'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _use24Hour
                      ? lang.tr(
                          'Showing 20:30 style timestamps',
                          'এখন 20:30 ফরম্যাটে সময় দেখাবে',
                        )
                      : lang.tr(
                          'Showing 8:30 PM style timestamps',
                          'এখন 8:30 PM ফরম্যাটে সময় দেখাবে',
                        ),
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                value: _use24Hour,
                onChanged: _toggle24Hour,
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(
                  Icons.cleaning_services_outlined,
                  color: tokens.error,
                ),
                title: Text(
                  lang.tr(
                    'Clear All Local Chat Cache',
                    'সব লোকাল চ্যাট ক্যাশ মুছুন',
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: tokens.error,
                  ),
                ),
                subtitle: Text(
                  lang.tr(
                    'Free up storage on this phone safely.',
                    'নিরাপদে এই ফোনের স্টোরেজ খালি করুন।',
                  ),
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                onTap: _confirmClearAllCache,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      color: tokens.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF00A884),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
