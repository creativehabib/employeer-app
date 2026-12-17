import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';

class AccountSuspendedScreen extends StatelessWidget {
  const AccountSuspendedScreen({
    super.key,
    required this.authViewModel,
    required this.languageController,
  });

  final AuthViewModel authViewModel;
  final LanguageController languageController;

  void _showContactAdminDialog(BuildContext context) {
    final lang = languageController;
    final user = authViewModel.currentUser;
    final msgText = lang.tr(
      'Hello Admin,\nMy account is currently inactive. Please reactivate my account.\nName: ${user?.fullName ?? ''}\nEmail: ${user?.email ?? ''}\nUser ID: ${user?.id ?? ''}',
      'আসসালামু আলাইকুম অ্যাডমিন,\nআমার অ্যাকাউন্টটি বর্তমানে নিষ্ক্রিয় (Inactive) দেখাচ্ছে। অনুগ্রহ করে অ্যাকাউন্টটি পুনরায় সক্রিয় করে দিন।\nনাম: ${user?.fullName ?? ''}\nইমেইল: ${user?.email ?? ''}\nইউজার আইডি: ${user?.id ?? ''}',
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              Icons.support_agent_rounded,
              color: AppTheme.primaryEmerald,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                lang.tr('Contact Admin', 'অ্যাডমিনের সাথে যোগাযোগ'),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr(
                'Copy the reactivation message below and send it to your administrator:',
                'নিচের বার্তাটি কপি করে আপনার অ্যাডমিনকে পাঠান:',
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                msgText,
                style: const TextStyle(fontSize: 12.5, height: 1.45),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(lang.tr('Close', 'বন্ধ করুন')),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: msgText));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      lang.tr(
                        'Message copied. Send it to your Admin.',
                        'বার্তা কপি হয়েছে। অ্যাডমিনকে পাঠিয়ে দিন।',
                      ),
                    ),
                  ),
                );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(lang.tr('Copy Message', 'বার্তা কপি করুন')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([authViewModel, languageController]),
      builder: (context, _) {
        final lang = languageController;
        final user = authViewModel.currentUser;

        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('Account Inactive', 'অ্যাকাউন্ট নিষ্ক্রিয়')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LanguageToggleButton(controller: lang),
              ),
              TextButton.icon(
                onPressed: authViewModel.signOut,
                icon: const Icon(Icons.logout_rounded),
                label: Text(lang.tr('Sign Out', 'লগআউট')),
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerRed.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.block_rounded,
                            size: 48,
                            color: AppTheme.dangerRed,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          lang.tr(
                            'Your Account Is Inactive',
                            'আপনার অ্যাকাউন্টটি নিষ্ক্রিয় রয়েছে',
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          lang.tr(
                            'Your account (${user?.email ?? ''}) has been deactivated by the administrator. Please contact your Admin to restore access.',
                            'অ্যাডমিন আপনার অ্যাকাউন্ট (${user?.email ?? ''}) সাময়িকভাবে নিষ্ক্রিয় করেছেন। পুনরায় লগইন ও অ্যাক্সেস পেতে অনুগ্রহ করে অ্যাডমিনের সাথে যোগাযোগ করুন।',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.mutedSlate,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _showContactAdminDialog(context),
                            icon: const Icon(Icons.support_agent_rounded),
                            label: Text(
                              lang.tr(
                                'Contact Admin',
                                'অ্যাডমিনের সাথে যোগাযোগ করুন',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: authViewModel.isLoading
                                ? null
                                : authViewModel.restoreSession,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              lang.tr(
                                'Check Status Again',
                                'স্ট্যাটাস পুনরায় যাচাই করুন',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
