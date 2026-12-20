import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/time_format_helper.dart';
import 'package:employeer_app/ui/features/community/view_models/call_controller.dart';
import 'package:employeer_app/ui/features/community/views/call_screen.dart';
import 'package:employeer_app/ui/features/community/views/chat_screen.dart';

/// WhatsApp-style Colleague Info screen opened when tapping a colleague's
/// name or row from Chats, Colleagues, or Calls.
class ColleagueInfoScreen extends StatelessWidget {
  const ColleagueInfoScreen({
    super.key,
    required this.myProfile,
    required this.peer,
    required this.languageController,
    this.recentCalls = const [],
  });

  static const Color _waEmerald = Color(0xFF00A884);

  final EmployeeProfile myProfile;
  final CommunityProfile peer;
  final LanguageController languageController;
  final List<CallSession> recentCalls;

  void _startCall(BuildContext context, {required bool isVideo}) {
    final controller = CallController(
      myUid: myProfile.id,
      myName: myProfile.fullName,
      myPhoto: myProfile.photoBase64,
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
          languageController: languageController,
        ),
      ),
    );
  }

  Future<void> _launchAction(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              languageController.tr(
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
    final lang = languageController;
    final bn = lang.isBn;
    final tokens = context.tokens;

    ImageProvider? avatarImg;
    final photo = peer.photoBase64;
    if (photo != null && photo.isNotEmpty) {
      try {
        avatarImg = MemoryImage(base64Decode(photo));
      } catch (_) {}
    }
    final initial = peer.fullName.trim().isNotEmpty
        ? peer.fullName.trim()[0].toUpperCase()
        : '?';
    final hasPhone = peer.showPhone && peer.phone.trim().isNotEmpty;
    final hasEmail = peer.email.trim().isNotEmpty;
    final location = [
      peer.upazila,
      peer.district,
    ].where((s) => s.trim().isNotEmpty).join(', ');

    final peerCalls = recentCalls
        .where((c) => c.callerId == peer.uid || c.calleeId == peer.uid)
        .take(5)
        .toList();

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.surface,
        elevation: 0,
        title: Text(
          lang.tr('Contact info', 'সহকর্মীর তথ্য'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: ListView(
        children: [
          Container(
            color: tokens.surface,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: _waEmerald.withValues(alpha: 0.14),
                  backgroundImage: avatarImg,
                  child: avatarImg == null
                      ? Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: _waEmerald,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        peer.fullName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    if (peer.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified_rounded,
                        size: 20,
                        color: _waEmerald,
                      ),
                    ],
                  ],
                ),
                if (peer.designation.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    peer.designation,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                if (hasPhone) ...[
                  const SizedBox(height: 4),
                  Text(
                    peer.phone,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _InfoActionTile(
                        icon: Icons.call_rounded,
                        label: lang.tr('Audio', 'অডিও'),
                        onTap: () => _startCall(context, isVideo: false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoActionTile(
                        icon: Icons.videocam_rounded,
                        label: lang.tr('Video', 'ভিডিও'),
                        onTap: () => _startCall(context, isVideo: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoActionTile(
                        icon: Icons.chat_rounded,
                        label: lang.tr('Message', 'মেসেজ'),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatScreen(
                                myProfile: myProfile,
                                peer: peer,
                                languageController: lang,
                                recentCalls: recentCalls,
                              ),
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
          const SizedBox(height: 10),
          Container(
            color: tokens.surface,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.tr('Workplace & Location', 'কর্মস্থল ও ঠিকানা'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _waEmerald,
                  ),
                ),
                const SizedBox(height: 12),
                if (peer.organizationName.isNotEmpty)
                  _InfoDetailRow(
                    icon: Icons.apartment_rounded,
                    title: peer.organizationName,
                    subtitle: peer.organizationType.label(bn),
                  ),
                if (peer.department.isNotEmpty)
                  _InfoDetailRow(
                    icon: Icons.badge_outlined,
                    title: peer.department,
                    subtitle: lang.tr('Department', 'ডিপার্টমেন্ট'),
                  ),
                if (location.isNotEmpty)
                  _InfoDetailRow(
                    icon: Icons.location_on_outlined,
                    title: location,
                    subtitle: lang.tr('Area', 'এলাকা'),
                  ),
                if (hasEmail)
                  _InfoDetailRow(
                    icon: Icons.email_outlined,
                    title: peer.email,
                    subtitle: lang.tr('Email', 'ইমেইল'),
                    onTap: () => _launchAction(
                      context,
                      () => CommunityService.launchEmail(peer.email),
                    ),
                  ),
                if (hasPhone) ...[
                  _InfoDetailRow(
                    icon: Icons.chat_outlined,
                    title: lang.tr('WhatsApp Chat', 'হোয়াটসঅ্যাপ'),
                    subtitle: peer.phone,
                    onTap: () => _launchAction(
                      context,
                      () => CommunityService.launchWhatsApp(peer.phone),
                    ),
                  ),
                  _InfoDetailRow(
                    icon: Icons.phone_outlined,
                    title: lang.tr('Phone Call (SIM)', 'নরমাল ফোন কল'),
                    subtitle: peer.phone,
                    onTap: () => _launchAction(
                      context,
                      () => CommunityService.launchCall(peer.phone),
                    ),
                  ),
                  _InfoDetailRow(
                    icon: Icons.sms_outlined,
                    title: lang.tr('Send SMS', 'এসএমএস পাঠান'),
                    subtitle: peer.phone,
                    onTap: () => _launchAction(
                      context,
                      () => CommunityService.launchSms(peer.phone),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (peerCalls.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              color: tokens.surface,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.tr('Recent Calls', 'সাম্প্রতিক কল'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _waEmerald,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...peerCalls.map((c) {
                    final outgoing = c.callerId == myProfile.id;
                    final missed =
                        c.status == CallStatus.missed ||
                        c.status == CallStatus.rejected;
                    final timeStr = c.createdAt != null
                        ? TimeFormatHelper.formatCallTimestamp(
                            c.createdAt!,
                            bn: bn,
                          )
                        : '';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        outgoing
                            ? Icons.call_made_rounded
                            : Icons.call_received_rounded,
                        size: 18,
                        color: missed ? tokens.error : _waEmerald,
                      ),
                      title: Text(
                        outgoing
                            ? lang.tr('Outgoing', 'আউটগোয়িং')
                            : lang.tr('Incoming', 'ইনকামিং'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: missed ? tokens.error : tokens.textPrimary,
                        ),
                      ),
                      subtitle: Text(timeStr),
                      trailing: Icon(
                        c.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                        size: 18,
                        color: _waEmerald,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _InfoActionTile extends StatelessWidget {
  const _InfoActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  static const Color _waEmerald = Color(0xFF00A884);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _waEmerald, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoDetailRow extends StatelessWidget {
  const _InfoDetailRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: tokens.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
