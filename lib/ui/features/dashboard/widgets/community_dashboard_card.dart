import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/features/community/views/community_screen.dart';

/// Compact Dashboard card for Community & Colleagues showing an overlapping
/// stack of colleague profile avatars (with active/offline dots) and opening
/// [CommunityScreen] on tap.
class CommunityDashboardCard extends StatefulWidget {
  const CommunityDashboardCard({
    super.key,
    required this.myProfile,
    required this.lang,
  });

  final EmployeeProfile myProfile;
  final LanguageController lang;

  @override
  State<CommunityDashboardCard> createState() => _CommunityDashboardCardState();
}

class _CommunityDashboardCardState extends State<CommunityDashboardCard> {
  List<CommunityProfile> _profiles = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cached = await CommunityService.loadCachedProfiles();
    if (mounted && cached.isNotEmpty) {
      setState(() => _profiles = cached);
    }
    try {
      final fresh = await CommunityService.fetchProfiles();
      if (mounted) {
        setState(() => _profiles = fresh);
      }
    } catch (_) {
      // Safe no-op when offline or in test environment.
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final tokens = context.tokens;
    final others = _profiles
        .where((p) => p.uid != widget.myProfile.id)
        .toList();

    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => CommunityScreen(
                myProfile: widget.myProfile,
                languageController: lang,
              ),
            ),
          );
          if (mounted) _load();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.secondaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.groups_rounded,
                  color: tokens.secondaryAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lang.tr('Community & Colleagues', 'সহকর্মী ও কমিউনিটি'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      others.isNotEmpty
                          ? lang.tr(
                              '${others.length} colleagues • Call & WhatsApp',
                              '${others.length} জন সহকর্মী • কল ও হোয়াটসঅ্যাপ',
                            )
                          : lang.tr(
                              'Find office & district colleagues • Call & WhatsApp',
                              'অফিস ও এলাকার সহকর্মী খুঁজুন • কল ও হোয়াটসঅ্যাপ',
                            ),
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
