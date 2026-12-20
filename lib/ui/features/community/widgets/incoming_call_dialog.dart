import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/ui/core/app_strings.dart';

class IncomingCallDialog extends StatelessWidget {
  const IncomingCallDialog({
    super.key,
    required this.session,
    required this.languageController,
    required this.onAccept,
    required this.onDecline,
  });

  static const Color _waBg = Color(0xFF0B141A);
  static const Color _waGreen = Color(0xFF00A884);
  static const Color _waRed = Color(0xFFEA0038);

  final CallSession session;
  final LanguageController languageController;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final lang = languageController;

    ImageProvider? avatarImg;
    final photo = session.callerPhoto;
    if (photo != null && photo.isNotEmpty) {
      try {
        avatarImg = MemoryImage(base64Decode(photo));
      } catch (_) {}
    }
    final initial = session.callerName.trim().isNotEmpty
        ? session.callerName.trim()[0].toUpperCase()
        : '?';

    return Dialog(
      backgroundColor: _waBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  session.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                  size: 14,
                  color: _waGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  session.isVideo
                      ? lang.tr('Incoming video call', 'ইনকামিং ভিডিও কল')
                      : lang.tr('Incoming voice call', 'ইনকামিং ভয়েস কল'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _waGreen.withValues(alpha: 0.45),
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 42,
                backgroundColor: const Color(0xFF2A3942),
                backgroundImage: avatarImg,
                child: avatarImg == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              session.callerName,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CircleCallChoice(
                  icon: Icons.call_end_rounded,
                  label: lang.tr('Decline', 'কাটুন'),
                  color: _waRed,
                  onTap: onDecline,
                ),
                _CircleCallChoice(
                  icon: session.isVideo
                      ? Icons.videocam_rounded
                      : Icons.call_rounded,
                  label: lang.tr('Accept', 'রিসিভ'),
                  color: _waGreen,
                  onTap: onAccept,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleCallChoice extends StatelessWidget {
  const _CircleCallChoice({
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: onTap,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
