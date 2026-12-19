import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_location_service.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

enum _CommunityTab { suggested, office, area, all }

/// Full-screen Community & Colleagues Directory with Facebook-style smart
/// matching (same office → same upazila → same district → same sector) and
/// one-tap Call / WhatsApp / SMS / Email buttons.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.myProfile,
    required this.languageController,
    this.profilesLoader,
  });

  final EmployeeProfile myProfile;
  final LanguageController languageController;
  final Future<List<CommunityProfile>> Function()? profilesLoader;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _CommunityTab _tab = _CommunityTab.suggested;
  List<CommunityProfile> _profiles = const [];
  bool _loading = true;
  bool _showPhone = true;
  bool _syncingMine = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final pref = await CommunityService.loadShowPhonePreference(
      widget.myProfile.id,
    );
    if (mounted) setState(() => _showPhone = pref);
    // Load cached list immediately for instant render
    if (widget.profilesLoader == null) {
      final cached = await CommunityService.loadCachedProfiles();
      if (mounted && cached.isNotEmpty) {
        setState(() {
          _profiles = cached;
          _loading = false;
        });
      }
      // Keep my own safe public profile up to date in the background
      CommunityService.syncMyPublicProfile(widget.myProfile, showPhone: pref);
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    if (mounted && _profiles.isEmpty) {
      setState(() => _loading = true);
    }
    final list = widget.profilesLoader != null
        ? await widget.profilesLoader!()
        : await CommunityService.fetchProfiles();
    if (!mounted) return;
    setState(() {
      _profiles = list;
      _loading = false;
    });
  }

  Future<void> _openPrivacySheet() async {
    final lang = widget.languageController;
    final tokens = context.tokens;
    var tempShowPhone = _showPhone;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.softTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.privacy_tip_outlined,
                      color: tokens.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      lang.tr('Community Privacy', 'কমিউনিটি প্রাইভেসি'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                lang.tr(
                  'Only your name, designation, office, district, and photo are shown in Community. Your salary, loans, and leaves are always 100% private.',
                  'কমিউনিটিতে শুধু আপনার নাম, পদবি, অফিস, জেলা ও ছবি দেখাবে। আপনার বেতন, লোন ও ছুটির তথ্য সবসময় সম্পূর্ণ গোপন থাকে।',
                ),
                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              Material(
                color: tokens.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
                child: SwitchListTile(
                  value: tempShowPhone,
                  onChanged: (v) => setSheet(() => tempShowPhone = v),
                  title: Text(
                    lang.tr(
                      'Allow Call / WhatsApp / Email',
                      'কল, হোয়াটসঅ্যাপ ও ইমেইলের অনুমতি দিন',
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    lang.tr(
                      'Let verified colleagues contact you directly.',
                      'অন্যান্য সহকর্মীরা যেন আপনার সাথে সরাসরি যোগাযোগ করতে পারেন।',
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(ctx).pop(tempShowPhone),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(lang.tr('Save & Sync Profile', 'সংরক্ষণ ও সিঙ্ক')),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == null) return;
    setState(() {
      _showPhone = confirmed;
      _syncingMine = true;
    });
    final res = await CommunityService.syncMyPublicProfile(
      widget.myProfile,
      showPhone: confirmed,
    );
    if (!mounted) return;
    setState(() => _syncingMine = false);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: res.cloudError != null
              ? tokens.error
              : tokens.success,
          content: Text(
            res.cloudError != null
                ? lang.tr(
                    'Saved locally only: ${res.cloudError}',
                    'লোকালি সেভ হয়েছে: ${res.cloudError}',
                  )
                : lang.tr(
                    'Your community profile & privacy settings updated.',
                    'আপনার কমিউনিটি প্রোফাইল ও প্রাইভেসি সেটিংস আপডেট হয়েছে।',
                  ),
          ),
        ),
      );
  }

  List<CommunityProfile> _filteredProfiles() {
    final me = widget.myProfile;
    final q = _searchCtrl.text.trim().toLowerCase();

    final others = _profiles.where((p) => p.uid != me.id).where((p) {
      if (q.isNotEmpty) {
        final hay =
            '${p.fullName} ${p.designation} ${p.organizationName} ${p.district} ${p.upazila}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return switch (_tab) {
        _CommunityTab.suggested => p.matchScore(me) > 0,
        _CommunityTab.office => p.isSameOffice(me),
        _CommunityTab.area => p.isSameArea(me),
        _CommunityTab.all => true,
      };
    }).toList();

    others.sort((a, b) => b.matchScore(me).compareTo(a.matchScore(me)));
    // Fallback on Suggested tab: if no close matches yet, show everyone sorted by relevance
    if (_tab == _CommunityTab.suggested && others.isEmpty && q.isEmpty) {
      final fallback = _profiles.where((p) => p.uid != me.id).toList()
        ..sort((a, b) => b.matchScore(me).compareTo(a.matchScore(me)));
      return fallback;
    }
    return others;
  }

  String _relationBadge(CommunityProfile p, bool bn) {
    final me = widget.myProfile;
    if (p.isSameOffice(me)) {
      return bn ? 'একই অফিস' : 'Same Office';
    }
    final myUpazila = me.upazila.trim().toLowerCase();
    if (myUpazila.isNotEmpty && p.upazila.trim().toLowerCase() == myUpazila) {
      return bn ? 'একই উপজেলা' : 'Same Upazila';
    }
    final myDist = me.district.trim().toLowerCase();
    if (myDist.isNotEmpty && p.district.trim().toLowerCase() == myDist) {
      return bn ? 'একই জেলা' : 'Same District';
    }
    if (p.organizationType == me.organizationType) {
      return p.organizationType.label(bn);
    }
    return p.organizationType.label(bn);
  }

  Future<void> _launchAction(Future<bool> Function() action) async {
    final ok = await action();
    if (!ok && mounted) {
      final lang = widget.languageController;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              lang.tr(
                'Could not open app on this device.',
                'এই ডিভাইসে অ্যাপটি খোলা যায়নি।',
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final list = _filteredProfiles();

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr('Community & Colleagues', 'সহকর্মী ও কমিউনিটি'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              lang.tr(
                'Connect with office & local members',
                'আপনার অফিস ও এলাকার সহকর্মীদের সাথে যুক্ত হন',
              ),
              style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _syncingMine ? null : _openPrivacySheet,
            icon: const Icon(Icons.privacy_tip_outlined),
            tooltip: lang.tr('Privacy Settings', 'প্রাইভেসি সেটিংস'),
          ),
          IconButton(
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: lang.tr('Refresh', 'রিফ্রেশ'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                hintText: lang.tr(
                  'Search name, office, district...',
                  'নাম, অফিস বা জেলা দিয়ে খুঁজুন...',
                ),
                isDense: true,
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _tabChip(
                  _CommunityTab.suggested,
                  lang.tr('Suggested', 'সাজেশন'),
                  Icons.auto_awesome_rounded,
                ),
                const SizedBox(width: 8),
                _tabChip(
                  _CommunityTab.office,
                  lang.tr('My Office', 'একই অফিস'),
                  Icons.business_outlined,
                ),
                const SizedBox(width: 8),
                _tabChip(
                  _CommunityTab.area,
                  lang.tr('My Area', 'একই এলাকা'),
                  Icons.location_on_outlined,
                ),
                const SizedBox(width: 8),
                _tabChip(
                  _CommunityTab.all,
                  lang.tr('All Members', 'সবাই'),
                  Icons.groups_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (!_loading && _profiles.any((p) => p.uid != widget.myProfile.id))
            _buildAvatarStrip(lang, bn),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: AppEmptyState(
                      icon: Icons.groups_outlined,
                      title: lang.tr(
                        'No matching colleagues found yet.',
                        'এখনো কোনো মিল পাওয়া সহকর্মী নেই।',
                      ),
                      subtitle: lang.tr(
                        'Complete your office, district & upazila in Profile Setup to get smart suggestions.',
                        'স্মার্ট সাজেশন পেতে প্রোফাইল সেটআপে আপনার প্রতিষ্ঠান, জেলা ও উপজেলা যোগ করুন।',
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) =>
                          _buildProfileCard(list[idx], lang, bn),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarStrip(LanguageController lang, bool bn) {
    final tokens = context.tokens;
    final others = _profiles.where((p) => p.uid != widget.myProfile.id).toList()
      ..sort((a, b) {
        if (a.isRecentlyActive != b.isRecentlyActive) {
          return a.isRecentlyActive ? -1 : 1;
        }
        return b
            .matchScore(widget.myProfile)
            .compareTo(a.matchScore(widget.myProfile));
      });
    final activeCount = others.where((p) => p.isRecentlyActive).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
          child: Row(
            children: [
              Text(
                lang.tr('Active & Nearby', 'সক্রিয় ও সহকর্মীবৃন্দ'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: activeCount > 0
                      ? tokens.successSoft
                      : tokens.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  activeCount > 0
                      ? '$activeCount ${lang.tr('Active', 'সক্রিয়')}'
                      : '${others.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: activeCount > 0
                        ? tokens.success
                        : tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: others.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, idx) {
              final p = others[idx];
              final firstName = p.fullName.trim().split(' ').first;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openQuickContactSheet(p, lang, bn),
                child: SizedBox(
                  width: 60,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ProfileAvatar(
                            fullName: p.fullName,
                            photoBase64: p.photoBase64,
                            radius: 25,
                            backgroundColor: tokens.softTint,
                            foregroundColor: tokens.primary,
                          ),
                          Positioned(
                            right: 1,
                            bottom: 1,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: p.isRecentlyActive
                                    ? tokens.success
                                    : tokens.textSecondary.withValues(
                                        alpha: 0.55,
                                      ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: tokens.background,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  void _openQuickContactSheet(
    CommunityProfile p,
    LanguageController lang,
    bool bn,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: _buildProfileCard(p, lang, bn),
      ),
    );
  }

  Widget _tabChip(_CommunityTab value, String label, IconData icon) {
    final active = _tab == value;
    final tokens = context.tokens;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: active ? tokens.primary : tokens.textSecondary,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      selected: active,
      onSelected: (_) => setState(() => _tab = value),
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildProfileCard(
    CommunityProfile p,
    LanguageController lang,
    bool bn,
  ) {
    final tokens = context.tokens;
    final distLabel =
        BdLocationService.districtByIdOrName(p.district)?.label(bn) ??
        p.district;
    final locText = [
      p.upazila,
      distLabel,
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final hasPhone = p.showPhone && p.phone.trim().isNotEmpty;
    final hasEmail = p.showPhone && p.email.trim().isNotEmpty;
    final sameOffice = p.isSameOffice(widget.myProfile);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ProfileAvatar(
                    fullName: p.fullName,
                    photoBase64: p.photoBase64,
                    radius: 24,
                    backgroundColor: tokens.softTint,
                    foregroundColor: tokens.primary,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: p.isRecentlyActive
                            ? tokens.success
                            : tokens.textSecondary.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                        border: Border.all(color: tokens.surface, width: 2),
                      ),
                    ),
                  ),
                ],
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
                            p.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        if (p.isVerified) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: tokens.primary,
                          ),
                        ],
                      ],
                    ),
                    if (p.designation.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        p.designation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ],
                    if (p.organizationName.isNotEmpty)
                      Text(
                        p.organizationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: _relationBadge(p, bn),
                          tone: sameOffice
                              ? AppStatusTone.primary
                              : AppStatusTone.neutral,
                          compact: true,
                        ),
                        if (locText.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: tokens.textSecondary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                locText,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasPhone || hasEmail) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                if (hasPhone) ...[
                  Expanded(
                    child: _ContactButton(
                      icon: Icons.call_rounded,
                      label: lang.tr('Call', 'কল'),
                      color: tokens.primary,
                      onTap: () => _launchAction(
                        () => CommunityService.launchCall(p.phone),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ContactButton(
                      icon: Icons.chat_rounded,
                      label: lang.tr('WhatsApp', 'হোয়াটসঅ্যাপ'),
                      color: tokens.success,
                      onTap: () => _launchAction(
                        () => CommunityService.launchWhatsApp(p.phone),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ContactButton(
                      icon: Icons.sms_outlined,
                      label: lang.tr('SMS', 'এসএমএস'),
                      color: tokens.warning,
                      onTap: () => _launchAction(
                        () => CommunityService.launchSms(p.phone),
                      ),
                    ),
                  ),
                ],
                if (hasEmail) ...[
                  if (hasPhone) const SizedBox(width: 8),
                  Expanded(
                    child: _ContactButton(
                      icon: Icons.email_outlined,
                      label: lang.tr('Email', 'ইমেইল'),
                      color: tokens.secondaryAccent,
                      onTap: () => _launchAction(
                        () => CommunityService.launchEmail(p.email),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
