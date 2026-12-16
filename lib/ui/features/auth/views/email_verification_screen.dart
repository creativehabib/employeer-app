import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.authViewModel,
    required this.languageController,
  });

  final AuthViewModel authViewModel;
  final LanguageController languageController;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _resent = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.authViewModel,
        widget.languageController,
      ]),
      builder: (context, _) {
        final vm = widget.authViewModel;
        final lang = widget.languageController;
        final user = vm.currentUser;
        if (user == null) return const SizedBox.shrink();

        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('Email Verification', 'ইমেইল ভেরিফিকেশন')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LanguageToggleButton(controller: lang),
              ),
              TextButton.icon(
                onPressed: vm.signOut,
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
                          decoration: const BoxDecoration(
                            color: AppTheme.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mark_email_unread_rounded,
                            size: 48,
                            color: AppTheme.primaryEmerald,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          lang.tr(
                            'Verify Your Email Address',
                            'আপনার ইমেইল যাচাই করুন',
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          vm.isFirebaseReady
                              ? lang.tr(
                                  'A verification link has been sent to "${user.email}". Click the link in your inbox or spam folder, then tap the button below.',
                                  'অথেনটিক ব্যবহারকারী নিশ্চিত করতে "${user.email}" ঠিকানায় একটি ভেরিফিকেশন লিংক পাঠানো হয়েছে। ইনবক্স বা স্প্যাম ফোল্ডার থেকে লিংকে ক্লিক করে নিচের বাটনে চাপুন।',
                                )
                              : lang.tr(
                                  'In local preview mode, tap the button below to confirm "${user.email}". (With Firebase active, a real verification link is sent).',
                                  'লোকাল প্রিভিউ মোডে "${user.email}" অ্যাকাউন্টটি সক্রিয় করতে নিচের বাটনে চাপুন।',
                                ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.mutedSlate,
                            height: 1.5,
                          ),
                        ),
                        if (vm.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Text(
                              vm.errorMessage!,
                              style: TextStyle(color: Colors.orange.shade900),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        if (_resent) ...[
                          const SizedBox(height: 12),
                          Text(
                            lang.tr(
                              'Verification email resent.',
                              'নতুন ভেরিফিকেশন ইমেইল পাঠানো হয়েছে।',
                            ),
                            style: TextStyle(color: Colors.green.shade700),
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed:
                                vm.isLoading ? null : vm.verifyEmailStatus,
                            icon: const Icon(Icons.verified_user_rounded),
                            label: Text(
                              vm.isFirebaseReady
                                  ? lang.tr(
                                      'I Have Verified My Email',
                                      'আমি ইমেইল ভেরিফাই করেছি',
                                    )
                                  : lang.tr(
                                      'Confirm Verification',
                                      'ইমেইল ভেরিফাই নিশ্চিত করুন',
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: vm.isLoading
                                ? null
                                : () async {
                                    await vm.resendVerificationEmail();
                                    if (mounted) {
                                      setState(() => _resent = true);
                                    }
                                  },
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              lang.tr(
                                'Resend Verification Email',
                                'পুনরায় ভেরিফিকেশন ইমেইল পাঠান',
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
