import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

/// First-time Privacy & Data Guarantee disclaimer dialog shown to users so
/// they feel confident their salary, phone number, and personal records are
/// strictly protected and never leaked or shared without permission.
class PrivacyGuaranteeDialog extends StatelessWidget {
  const PrivacyGuaranteeDialog({
    super.key,
    required this.languageController,
    this.requireAccept = true,
  });

  static const String _acceptedKey = 'privacy_guarantee_accepted_v1';
  static const Color _waEmerald = Color(0xFF00A884);

  final LanguageController languageController;
  final bool requireAccept;

  static Future<void> showIfNeeded(
    BuildContext context, {
    required LanguageController languageController,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_acceptedKey) == true) return;
    } catch (_) {
      return;
    }
    if (!context.mounted) return;
    await show(
      context,
      languageController: languageController,
      requireAccept: true,
    );
  }

  static Future<void> show(
    BuildContext context, {
    required LanguageController languageController,
    bool requireAccept = false,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: !requireAccept,
      builder: (_) => PrivacyGuaranteeDialog(
        languageController: languageController,
        requireAccept: requireAccept,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = languageController;
    final tokens = context.tokens;

    return PopScope(
      canPop: !requireAccept,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _waEmerald.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: _waEmerald,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                lang.tr('Your Data is Private', 'আপনার তথ্য সম্পূর্ণ নিরাপদ'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                lang.tr(
                  'We take your privacy seriously. Before you continue, here is our commitment:',
                  'আমরা আপনার গোপনীয়তাকে সর্বোচ্চ গুরুত্ব দিই। ব্যবহার শুরুর আগে আমাদের প্রতিশ্রুতি জেনে নিন:',
                ),
                style: TextStyle(fontSize: 13, color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              _GuaranteeItem(
                icon: Icons.lock_rounded,
                text: lang.tr(
                  'Your salary, payslip, loan & leave records are private and never visible to other users.',
                  'আপনার বেতন, পে-স্লিপ, লোন ও ছুটির তথ্য সম্পূর্ণ গোপন থাকে—অন্য কোনো ইউজার তা দেখতে পাবেন না।',
                ),
              ),
              const SizedBox(height: 8),
              _GuaranteeItem(
                icon: Icons.phone_android_rounded,
                text: lang.tr(
                  'Phone number visibility is always under your control from Community Settings.',
                  'মোবাইল নম্বর অন্যরা দেখবে কি না, তা আপনি কমিউনিটি সেটিংস থেকে যেকোনো সময় বন্ধ বা চালু করতে পারবেন।',
                ),
              ),
              const SizedBox(height: 8),
              _GuaranteeItem(
                icon: Icons.forum_outlined,
                text: lang.tr(
                  '1-to-1 messages & calls are strictly restricted to verified participants only.',
                  'এক-থেকে-এক মেসেজ ও কল শুধুমাত্র ভেরিফায়েড অংশগ্রহণকারীদের মধ্যেই সীমাবদ্ধ থাকে।',
                ),
              ),
              const SizedBox(height: 8),
              _GuaranteeItem(
                icon: Icons.shield_outlined,
                text: lang.tr(
                  'No personal data is ever sold or leaked to third parties.',
                  'আপনার কোনো ব্যক্তিগত তথ্য কখনোই কারো কাছে বিক্রি বা প্রকাশ করা হয় না।',
                ),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _waEmerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () async {
                if (requireAccept) {
                  try {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(_acceptedKey, true);
                  } catch (_) {}
                }
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(
                requireAccept
                    ? lang.tr('I Agree & Continue', 'সম্মত হয়ে এগিয়ে যান')
                    : lang.tr('Close', 'বন্ধ করুন'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuaranteeItem extends StatelessWidget {
  const _GuaranteeItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: const Color(0xFF00A884)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.8,
              height: 1.35,
              color: context.tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
