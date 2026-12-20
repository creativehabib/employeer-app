import 'dart:async';

import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_location_service.dart';
import 'package:employeer_app/data/services/call_service.dart';
import 'package:employeer_app/data/services/chat_service.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/domain/models/chat_message.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/time_format_helper.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/community/view_models/call_controller.dart';
import 'package:employeer_app/ui/features/community/views/call_screen.dart';
import 'package:employeer_app/ui/features/community/views/chat_screen.dart';
import 'package:employeer_app/ui/features/community/views/colleague_info_screen.dart';

enum _CommunityTab { suggested, office, area, all }

enum _WhatsAppHubTab { chats, colleagues, calls }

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
  static const Color _waEmerald = Color(0xFF00A884);

  final TextEditingController _searchCtrl = TextEditingController();
  _WhatsAppHubTab _hubTab = _WhatsAppHubTab.chats;
  _CommunityTab _tab = _CommunityTab.suggested;
  String? _selectedOrgFilter;
  String? _selectedDeptFilter;
  List<CommunityProfile> _profiles = const [];
  List<CallSession> _callHistory = const [];
  Map<String, ChatThread> _threadsByPeer = const {};
  Map<String, int> _lastReadMsByChat = const {};
  StreamSubscription<List<ChatThread>>? _threadsSub;
  bool _loading = true;
  bool _showPhone = true;
  bool _syncingMine = false;

  @override
  void initState() {
    super.initState();
    _init();
    if (widget.profilesLoader == null) {
      _threadsSub = ChatService.watchMyThreads(widget.myProfile.id).listen((
        threads,
      ) async {
        final readMap = await ChatService.loadLastReadMap(
          threads.map((t) => t.chatId),
        );
        if (!mounted) return;
        final map = <String, ChatThread>{};
        for (final t in threads) {
          final peerUid = t.peerUidFor(widget.myProfile.id);
          if (peerUid.isNotEmpty) {
            map[peerUid] = t;
          }
        }
        setState(() {
          _threadsByPeer = map;
          _lastReadMsByChat = readMap;
        });
      });
    }
  }

  @override
  void dispose() {
    _threadsSub?.cancel();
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
    final calls = widget.profilesLoader != null
        ? const <CallSession>[]
        : await CallService.fetchCallHistory(widget.myProfile.id);
    if (!mounted) return;
    setState(() {
      _profiles = list;
      _callHistory = calls;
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

  List<MapEntry<String, int>> _facetOptions(
    String Function(CommunityProfile p) selector,
  ) {
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final p in _profiles) {
      if (p.uid == widget.myProfile.id) continue;
      final raw = selector(p).trim();
      if (raw.isEmpty) continue;
      final key = raw.toLowerCase();
      display.putIfAbsent(key, () => raw);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final items =
        display.entries.map((e) => MapEntry(e.value, counts[e.key]!)).toList()
          ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    return items;
  }

  Future<void> _pickFacetFilter({
    required String title,
    required String allLabel,
    required IconData icon,
    required List<MapEntry<String, int>> options,
    required String? currentValue,
    required ValueChanged<String?> onSelected,
  }) async {
    const clearSentinel = '__CLEAR_FACET__';
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _FilterPickerSheet(
        title: title,
        allLabel: allLabel,
        icon: icon,
        options: options,
        currentValue: currentValue,
        clearSentinel: clearSentinel,
        lang: widget.languageController,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      onSelected(picked == clearSentinel ? null : picked);
    });
  }

  List<CommunityProfile> _filteredProfiles() {
    final me = widget.myProfile;
    final q = _searchCtrl.text.trim().toLowerCase();
    final orgFilter = _selectedOrgFilter?.trim().toLowerCase();
    final deptFilter = _selectedDeptFilter?.trim().toLowerCase();

    final others = _profiles.where((p) => p.uid != me.id).where((p) {
      if (orgFilter != null &&
          p.organizationName.trim().toLowerCase() != orgFilter) {
        return false;
      }
      if (deptFilter != null &&
          p.department.trim().toLowerCase() != deptFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${p.fullName} ${p.designation} ${p.department} ${p.organizationName} ${p.district} ${p.upazila}'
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
    // Fallback on Suggested tab: if no close matches yet and no active filter,
    // show everyone sorted by relevance.
    if (_tab == _CommunityTab.suggested &&
        others.isEmpty &&
        q.isEmpty &&
        orgFilter == null &&
        deptFilter == null) {
      final fallback = _profiles.where((p) => p.uid != me.id).toList()
        ..sort((a, b) => b.matchScore(me).compareTo(a.matchScore(me)));
      return fallback;
    }
    return others;
  }

  String _relationBadge(CommunityProfile p, bool bn) {
    final me = widget.myProfile;
    final myDept = me.department.trim().toLowerCase();
    final sameDept =
        myDept.isNotEmpty && p.department.trim().toLowerCase() == myDept;
    if (p.isSameOffice(me) && sameDept) {
      return bn ? 'একই অফিস ও শাখা' : 'Same Dept';
    }
    if (p.isSameOffice(me)) {
      return bn ? 'একই অফিস' : 'Same Office';
    }
    if (sameDept) {
      return bn ? 'একই ডিপার্টমেন্ট' : 'Same Dept';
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

  bool _isThreadUnread(ChatThread? thread) {
    if (thread == null || thread.lastMessage.isEmpty) return false;
    if (thread.lastSenderId == widget.myProfile.id) return false;
    final updatedMs = thread.updatedAt?.millisecondsSinceEpoch ?? 0;
    if (updatedMs == 0) return false;
    return updatedMs > (_lastReadMsByChat[thread.chatId] ?? 0);
  }

  int get _unreadChatsCount =>
      _threadsByPeer.values.where(_isThreadUnread).length;

  Future<void> _openChat(CommunityProfile peer) async {
    final chatId = ChatThread.chatIdFor(widget.myProfile.id, peer.uid);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await ChatService.markChatRead(chatId);
    if (mounted) {
      setState(() {
        _lastReadMsByChat = {..._lastReadMsByChat, chatId: nowMs};
      });
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          myProfile: widget.myProfile,
          peer: peer,
          languageController: widget.languageController,
          recentCalls: _callHistory,
        ),
      ),
    );
  }

  void _openColleagueInfo(CommunityProfile peer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColleagueInfoScreen(
          myProfile: widget.myProfile,
          peer: peer,
          languageController: widget.languageController,
          recentCalls: _callHistory,
        ),
      ),
    );
  }

  void _startInAppCall(CommunityProfile peer, {required bool isVideo}) {
    final me = widget.myProfile;
    final controller = CallController(
      myUid: me.id,
      myName: me.fullName,
      myPhoto: me.photoBase64,
      peerUid: peer.uid,
      peerName: peer.fullName,
      peerPhoto: peer.photoBase64,
      isVideo: isVideo,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => CallScreen(
          controller: controller,
          languageController: widget.languageController,
        ),
      ),
    );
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
        backgroundColor: tokens.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr('Community & Colleagues', 'সহকর্মী ও কমিউনিটি'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: _waEmerald,
              ),
            ),
            Text(
              lang.tr(
                'Chats, colleagues & direct calls',
                'চ্যাট, সহকর্মী ও সরাসরি কলিং',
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
      body: switch (_hubTab) {
        _WhatsAppHubTab.chats => _buildChatsTab(list, lang, bn, tokens),
        _WhatsAppHubTab.colleagues => _buildColleaguesTab(list, lang, bn),
        _WhatsAppHubTab.calls => _buildCallsTab(lang, tokens),
      },
      floatingActionButton: _hubTab == _WhatsAppHubTab.chats
          ? FloatingActionButton(
              backgroundColor: _waEmerald,
              foregroundColor: Colors.white,
              onPressed: () =>
                  setState(() => _hubTab = _WhatsAppHubTab.colleagues),
              tooltip: lang.tr('All Colleagues', 'সব সহকর্মী'),
              child: const Icon(Icons.group_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _hubTab.index,
        backgroundColor: tokens.surface,
        indicatorColor: _waEmerald.withValues(alpha: 0.16),
        onDestinationSelected: (i) =>
            setState(() => _hubTab = _WhatsAppHubTab.values[i]),
        destinations: [
          NavigationDestination(
            icon: _unreadChatsCount > 0
                ? Badge(
                    backgroundColor: _waEmerald,
                    label: Text('$_unreadChatsCount'),
                    child: const Icon(Icons.chat_bubble_outline_rounded),
                  )
                : const Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: _unreadChatsCount > 0
                ? Badge(
                    backgroundColor: _waEmerald,
                    label: Text('$_unreadChatsCount'),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: _waEmerald,
                    ),
                  )
                : const Icon(Icons.chat_bubble_rounded, color: _waEmerald),
            label: lang.tr('Chats', 'চ্যাট'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups_rounded, color: _waEmerald),
            label: lang.tr('Colleagues', 'সহকর্মী'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.call_outlined),
            selectedIcon: const Icon(Icons.call_rounded, color: _waEmerald),
            label: lang.tr('Calls', 'কল'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(LanguageController lang) {
    return Column(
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
        const SizedBox(height: 6),
        _buildFacetFilterBar(lang),
      ],
    );
  }

  Widget _buildChatsTab(
    List<CommunityProfile> list,
    LanguageController lang,
    bool bn,
    dynamic tokens,
  ) {
    return Column(
      children: [
        _buildSearchAndFilters(lang),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: AppEmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: lang.tr(
                      'No matching colleagues found yet.',
                      'এখনো কোনো মিল পাওয়া সহকর্মী নেই।',
                    ),
                    subtitle: lang.tr(
                      'Tap Colleagues or adjust your filters to connect with members.',
                      'সহকর্মীদের সাথে যুক্ত হতে ফিল্টার পরিবর্তন করুন বা সহকর্মী ট্যাবে দেখুন।',
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(top: 4, bottom: 84),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: 78,
                      color: tokens.border.withValues(alpha: 0.6),
                    ),
                    itemBuilder: (context, idx) =>
                        _buildWhatsAppChatRow(list[idx], lang, bn, tokens),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildWhatsAppChatRow(
    CommunityProfile p,
    LanguageController lang,
    bool bn,
    dynamic tokens,
  ) {
    final thread = _threadsByPeer[p.uid];
    final subtitleParts = [
      p.designation,
      p.department,
      p.organizationName,
    ].where((s) => s.trim().isNotEmpty).toList();
    final defaultSubtitle = subtitleParts.isNotEmpty
        ? subtitleParts.join(' • ')
        : p.organizationType.label(bn);
    final subtitle = (thread != null && thread.lastMessage.isNotEmpty)
        ? (thread.lastSenderId == widget.myProfile.id
              ? '${lang.tr('You', 'আপনি')}: ${thread.lastMessage}'
              : thread.lastMessage)
        : defaultSubtitle;
    final threadTime = thread?.updatedAt;
    final unread = _isThreadUnread(thread);
    final trailingLabel = threadTime != null
        ? TimeFormatHelper.formatChatListTime(threadTime, bn: bn)
        : _relationBadge(p, bn);

    return InkWell(
      onTap: () => _openChat(p),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileAvatar(
                  fullName: p.fullName,
                  photoBase64: p.photoBase64,
                  radius: 25,
                  backgroundColor: _waEmerald.withValues(alpha: 0.14),
                  foregroundColor: _waEmerald,
                ),
                if (p.isRecentlyActive)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: _waEmerald,
                        shape: BoxShape.circle,
                        border: Border.all(color: tokens.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                            if (p.isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 15,
                                color: _waEmerald,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        trailingLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              thread != null || p.isSameOffice(widget.myProfile)
                              ? _waEmerald
                              : tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: unread
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: unread
                                ? tokens.textPrimary
                                : tokens.textSecondary,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: const BoxDecoration(
                            color: _waEmerald,
                            shape: BoxShape.circle,
                          ),
                          child: const Text(
                            '1',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _QuickCallIconButton(
              icon: Icons.call_rounded,
              tooltip: lang.tr('Voice Call', 'অডিও কল'),
              onTap: () => _startInAppCall(p, isVideo: false),
            ),
            const SizedBox(width: 4),
            _QuickCallIconButton(
              icon: Icons.videocam_rounded,
              tooltip: lang.tr('Video Call', 'ভিডিও কল'),
              onTap: () => _startInAppCall(p, isVideo: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColleaguesTab(
    List<CommunityProfile> list,
    LanguageController lang,
    bool bn,
  ) {
    return Column(
      children: [
        _buildSearchAndFilters(lang),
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
    );
  }

  Widget _buildCallsTab(LanguageController lang, dynamic tokens) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_callHistory.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: AppEmptyState(
          icon: Icons.call_outlined,
          title: lang.tr('No recent calls yet.', 'এখনো কোনো কল হিস্ট্রি নেই।'),
          subtitle: lang.tr(
            'Tap the Voice or Video icon next to any colleague to start an in-app call.',
            'যেকোনো সহকর্মীর নামের পাশের অডিও বা ভিডিও আইকনে ট্যাপ করে ইন-অ্যাপ কল শুরু করুন।',
          ),
        ),
      );
    }

    final myUid = widget.myProfile.id;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _callHistory.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: 76,
          color: tokens.border.withValues(alpha: 0.6),
        ),
        itemBuilder: (context, idx) {
          final c = _callHistory[idx];
          final outgoing = c.callerId == myUid;
          final peerUid = outgoing ? c.calleeId : c.callerId;
          final peerName = c.peerNameFor(myUid);
          final peerPhoto = c.peerPhotoFor(myUid);
          final missed =
              c.status == CallStatus.missed || c.status == CallStatus.rejected;
          final missedRed = const Color(0xFFEA0038);
          final dt = c.createdAt;
          final timeLabel = dt != null
              ? TimeFormatHelper.formatCallTimestamp(dt, bn: lang.isBn)
              : '';

          final matchedPeer = _profiles.cast<CommunityProfile?>().firstWhere(
            (p) => p?.uid == peerUid,
            orElse: () => null,
          );

          return ListTile(
            leading: ProfileAvatar(
              fullName: peerName,
              photoBase64: peerPhoto,
              radius: 23,
              backgroundColor: _waEmerald.withValues(alpha: 0.14),
              foregroundColor: _waEmerald,
            ),
            title: Text(
              peerName.isNotEmpty ? peerName : lang.tr('Colleague', 'সহকর্মী'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: missed ? missedRed : tokens.textPrimary,
              ),
            ),
            subtitle: Row(
              children: [
                Icon(
                  outgoing
                      ? Icons.call_made_rounded
                      : Icons.call_received_rounded,
                  size: 15,
                  color: missed ? missedRed : _waEmerald,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    timeLabel.isNotEmpty
                        ? timeLabel
                        : (outgoing
                              ? lang.tr('Outgoing', 'আউটগোয়িং')
                              : lang.tr('Incoming', 'ইনকামিং')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            trailing: _QuickCallIconButton(
              icon: c.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
              tooltip: c.isVideo
                  ? lang.tr('Video Call', 'ভিডিও কল')
                  : lang.tr('Voice Call', 'অডিও কল'),
              onTap: () {
                final target =
                    matchedPeer ??
                    CommunityProfile(
                      uid: peerUid,
                      fullName: peerName,
                      designation: '',
                      organizationName: '',
                      organizationType: OrganizationType.government,
                      division: '',
                      district: '',
                      showPhone: false,
                      photoBase64: peerPhoto,
                    );
                _startInAppCall(target, isVideo: c.isVideo);
              },
            ),
            onTap: matchedPeer != null
                ? () => _openColleagueInfo(matchedPeer)
                : null,
          );
        },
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
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openColleagueInfo(p),
            child: Row(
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
                      if (p.organizationName.isNotEmpty ||
                          p.department.isNotEmpty)
                        Text(
                          [
                            p.department,
                            p.organizationName,
                          ].where((s) => s.trim().isNotEmpty).join(' • '),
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
                const SizedBox(width: 8),
                _QuickCallIconButton(
                  icon: Icons.call_rounded,
                  tooltip: lang.tr('Voice Call', 'অডিও কল'),
                  onTap: () => _startInAppCall(p, isVideo: false),
                ),
                const SizedBox(width: 6),
                _QuickCallIconButton(
                  icon: Icons.videocam_rounded,
                  tooltip: lang.tr('Video Call', 'ভিডিও কল'),
                  onTap: () => _startInAppCall(p, isVideo: true),
                ),
              ],
            ),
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

  Widget _buildFacetFilterBar(LanguageController lang) {
    final tokens = context.tokens;
    final orgOptions = _facetOptions((p) => p.organizationName);
    final deptOptions = _facetOptions((p) => p.department);
    final hasActive = _selectedOrgFilter != null || _selectedDeptFilter != null;

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _facetChip(
            icon: Icons.apartment_rounded,
            label:
                _selectedOrgFilter ?? lang.tr('All Offices', 'সব প্রতিষ্ঠান'),
            active: _selectedOrgFilter != null,
            onTap: () => _pickFacetFilter(
              title: lang.tr('Filter by Office', 'প্রতিষ্ঠান অনুযায়ী ফিল্টার'),
              allLabel: lang.tr('All Offices', 'সব প্রতিষ্ঠান'),
              icon: Icons.apartment_rounded,
              options: orgOptions,
              currentValue: _selectedOrgFilter,
              onSelected: (v) => _selectedOrgFilter = v,
            ),
          ),
          const SizedBox(width: 8),
          _facetChip(
            icon: Icons.badge_outlined,
            label:
                _selectedDeptFilter ?? lang.tr('All Depts', 'সব ডিপার্টমেন্ট'),
            active: _selectedDeptFilter != null,
            onTap: () => _pickFacetFilter(
              title: lang.tr(
                'Filter by Department',
                'ডিপার্টমেন্ট অনুযায়ী ফিল্টার',
              ),
              allLabel: lang.tr('All Departments', 'সব ডিপার্টমেন্ট'),
              icon: Icons.badge_outlined,
              options: deptOptions,
              currentValue: _selectedDeptFilter,
              onSelected: (v) => _selectedDeptFilter = v,
            ),
          ),
          if (hasActive) ...[
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() {
                _selectedOrgFilter = null;
                _selectedDeptFilter = null;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tokens.error.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: tokens.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.close_rounded, size: 14, color: tokens.error),
                    const SizedBox(width: 4),
                    Text(
                      lang.tr('Clear', 'মুছুন'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tokens.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _facetChip({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? tokens.primary.withValues(alpha: 0.12)
              : tokens.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? tokens.primary : tokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? tokens.primary : tokens.textSecondary,
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? tokens.primary : tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: active ? tokens.primary : tokens.textSecondary,
            ),
          ],
        ),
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

class _FilterPickerSheet extends StatefulWidget {
  const _FilterPickerSheet({
    required this.title,
    required this.allLabel,
    required this.icon,
    required this.options,
    required this.currentValue,
    required this.clearSentinel,
    required this.lang,
  });

  final String title;
  final String allLabel;
  final IconData icon;
  final List<MapEntry<String, int>> options;
  final String? currentValue;
  final String clearSentinel;
  final LanguageController lang;

  @override
  State<_FilterPickerSheet> createState() => _FilterPickerSheetState();
}

class _FilterPickerSheetState extends State<_FilterPickerSheet> {
  final TextEditingController _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final q = _queryCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options.where((e) => e.key.toLowerCase().contains(q)).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _queryCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  hintText: widget.lang.tr('Search...', 'খুঁজুন...'),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.all_inclusive_rounded,
                        size: 20,
                        color: widget.currentValue == null
                            ? tokens.primary
                            : tokens.textSecondary,
                      ),
                      title: Text(
                        widget.allLabel,
                        style: TextStyle(
                          fontWeight: widget.currentValue == null
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: widget.currentValue == null
                              ? tokens.primary
                              : tokens.textPrimary,
                        ),
                      ),
                      trailing: widget.currentValue == null
                          ? Icon(Icons.check_rounded, color: tokens.primary)
                          : null,
                      onTap: () =>
                          Navigator.of(context).pop(widget.clearSentinel),
                    ),
                    const Divider(height: 1),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          widget.lang.tr(
                            'No matching options yet.',
                            'এখনো কোনো মিল পাওয়া যায়নি।',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.textSecondary,
                          ),
                        ),
                      )
                    else
                      ...filtered.map((entry) {
                        final selected =
                            widget.currentValue?.toLowerCase() ==
                            entry.key.toLowerCase();
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            widget.icon,
                            size: 19,
                            color: selected
                                ? tokens.primary
                                : tokens.textSecondary,
                          ),
                          title: Text(
                            entry.key,
                            style: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? tokens.primary
                                  : tokens.textPrimary,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceMuted,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${entry.value}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                              if (selected) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.check_rounded,
                                  color: tokens.primary,
                                  size: 18,
                                ),
                              ],
                            ],
                          ),
                          onTap: () => Navigator.of(context).pop(entry.key),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCallIconButton extends StatelessWidget {
  const _QuickCallIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  static const Color _waEmerald = Color(0xFF00A884);

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _waEmerald.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 19, color: _waEmerald),
        ),
      ),
    );
  }
}
