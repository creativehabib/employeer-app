import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

Future<bool> showSignOutConfirmationSheet(
  BuildContext context, {
  required LanguageController lang,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SignOutConfirmationSheet(lang: lang),
  );
  return result == true;
}

class SignOutConfirmationSheet extends StatelessWidget {
  const SignOutConfirmationSheet({super.key, required this.lang});

  final LanguageController lang;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.inkDark;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: cs.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.logout_rounded, color: cs.error, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            lang.tr('Sign Out of Account?', 'অ্যাকাউন্ট থেকে লগআউট করবেন?'),
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              color: primaryText,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            lang.tr(
              'Your saved theme and language preferences stay preserved on this device.',
              'আপনার সেট করা থিম ও ভাষার পছন্দ এই ডিভাইসে সংরক্ষিত থাকবে।',
            ),
            style: TextStyle(fontSize: 13.5, color: secondaryText, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(lang.tr('Cancel', 'বাতিল')),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(lang.tr('Sign Out', 'লগআউট')),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
