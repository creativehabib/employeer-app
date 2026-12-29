import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'package:employeer_app/data/services/ringtone_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/features/community/view_models/call_controller.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.controller,
    required this.languageController,
  });

  final CallController controller;
  final LanguageController languageController;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  static const Color _waBgTop = Color(0xFF0B141A);
  static const Color _waBgBottom = Color(0xFF102522);
  static const Color _waDock = Color(0xFF1F2C34);
  static const Color _waEndRed = Color(0xFFEA0038);

  late final AnimationController _pulseCtrl;
  bool _closing = false;
  bool _swapLocalAndRemote = false;
  Offset? _pipPosition;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    widget.controller.addListener(_onCallChanged);
    widget.controller.initialize();
    if (!widget.controller.isIncoming) {
      RingtoneService.startRingback();
    }
  }

  void _onCallChanged() {
    if (!mounted) return;
    final status = widget.controller.status;
    if (status != CallStatus.ringing) {
      RingtoneService.stop();
    }
    if ((status == CallStatus.rejected ||
            status == CallStatus.ended ||
            status == CallStatus.missed) &&
        !_closing) {
      _closing = true;
      Future.delayed(const Duration(milliseconds: 1100), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  void dispose() {
    RingtoneService.stop();
    _pulseCtrl.dispose();
    widget.controller.removeListener(_onCallChanged);
    widget.controller.dispose();
    super.dispose();
  }

  String _statusLabel(LanguageController lang) {
    final c = widget.controller;
    if (c.errorMessage != null) {
      return lang.tr('Call failed', 'কল সংযোগ ব্যর্থ হয়েছে');
    }
    return switch (c.status) {
      CallStatus.ringing =>
        c.isIncoming
            ? lang.tr('Connecting...', 'সংযুক্ত হচ্ছে...')
            : lang.tr('Ringing', 'রিং হচ্ছে'),
      CallStatus.accepted =>
        c.mediaConnected
            ? (c.elapsedSeconds > 0
                  ? c.formattedDuration
                  : lang.tr('Connected', 'সংযুক্ত'))
            : (c.iceState == RTCIceConnectionState.RTCIceConnectionStateFailed
                  ? lang.tr(
                      'Network blocked (TURN needed)',
                      'নেটওয়ার্ক ব্লক হয়েছে (TURN সার্ভার প্রয়োজন)',
                    )
                  : lang.tr(
                      'Connecting media...',
                      'অডিও/ভিডিও সংযোগ হচ্ছে...',
                    )),
      CallStatus.rejected => lang.tr('Declined', 'কল কাটা হয়েছে'),
      CallStatus.missed => lang.tr('No answer', 'উত্তর পাওয়া যায়নি'),
      CallStatus.ended => lang.tr('Call ended', 'কল শেষ হয়েছে'),
    };
  }

  Widget _buildAvatar(String name, String? photoBase64, double radius) {
    ImageProvider? img;
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        img = MemoryImage(base64Decode(photoBase64));
      } catch (_) {}
    }
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF2A3942),
      backgroundImage: img,
      child: img == null
          ? Text(
              initial,
              style: TextStyle(
                fontSize: radius * 0.72,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final showRemoteVideo = c.isVideo && c.hasRemoteVideo;
        final swapActive = showRemoteVideo && _swapLocalAndRemote;
        final isRinging = c.status == CallStatus.ringing;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            await c.hangUp();
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          child: Scaffold(
            backgroundColor: _waBgTop,
            body: Stack(
              fit: StackFit.expand,
              children: [
                if (showRemoteVideo)
                  RTCVideoView(
                    swapActive ? c.localRenderer : c.remoteRenderer,
                    mirror: swapActive,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  )
                else
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_waBgTop, _waBgBottom, _waBgTop],
                      ),
                    ),
                  ),

                // Top WhatsApp-style header + encryption subtitle
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () async {
                                await c.hangUp();
                                if (context.mounted &&
                                    Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              },
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white70,
                                size: 30,
                              ),
                            ),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.lock_rounded,
                                    size: 12,
                                    color: Colors.white60,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    lang.tr(
                                      'End-to-end encrypted',
                                      'এন্ড-টু-এন্ড এনক্রিপ্টেড',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (c.isVideo)
                              IconButton(
                                onPressed: c.switchCamera,
                                icon: const Icon(
                                  Icons.cameraswitch_rounded,
                                  color: Colors.white,
                                  size: 23,
                                ),
                              )
                            else
                              const SizedBox(width: 48),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          c.peerName,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            shadows: [
                              Shadow(blurRadius: 10, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _statusLabel(lang),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(blurRadius: 8, color: Colors.black45),
                          ],
                        ),
                      ),
                      if (!showRemoteVideo) ...[
                        const Spacer(flex: 2),
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (context, child) {
                            final t = _pulseCtrl.value;
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                if (isRinging)
                                  Container(
                                    width: 142 + (t * 44),
                                    height: 142 + (t * 44),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(
                                        0xFF00A884,
                                      ).withValues(alpha: (1 - t) * 0.25),
                                    ),
                                  ),
                                child!,
                              ],
                            );
                          },
                          child: _buildAvatar(c.peerName, c.peerPhoto, 66),
                        ),
                        const Spacer(flex: 3),
                      ] else
                        const Spacer(),
                    ],
                  ),
                ),

                // Draggable & tappable-to-swap PiP window for video calls
                if (c.isVideo && (c.cameraEnabled || swapActive))
                  Builder(
                    builder: (context) {
                      const double pipW = 104;
                      const double pipH = 148;
                      final media = MediaQuery.of(context);
                      final size = media.size;
                      final minX = 12.0;
                      final maxX = (size.width - pipW - 12.0).clamp(
                        minX,
                        double.infinity,
                      );
                      final minY = media.padding.top + 64.0;
                      final maxY =
                          (size.height - pipH - 118.0 - media.padding.bottom)
                              .clamp(minY, double.infinity);

                      final pos = _pipPosition ?? Offset(maxX, maxY);
                      final left = pos.dx.clamp(minX, maxX);
                      final top = pos.dy.clamp(minY, maxY);

                      return Positioned(
                        left: left,
                        top: top,
                        width: pipW,
                        height: pipH,
                        child: GestureDetector(
                          onTap: showRemoteVideo
                              ? () => setState(
                                  () => _swapLocalAndRemote =
                                      !_swapLocalAndRemote,
                                )
                              : null,
                          onPanUpdate: (details) {
                            setState(() {
                              _pipPosition = Offset(
                                (left + details.delta.dx).clamp(minX, maxX),
                                (top + details.delta.dy).clamp(minY, maxY),
                              );
                            });
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                  width: 1.4,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black45,
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: RTCVideoView(
                                swapActive ? c.remoteRenderer : c.localRenderer,
                                mirror: !swapActive,
                                objectFit: RTCVideoViewObjectFit
                                    .RTCVideoViewObjectFitCover,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // WhatsApp-style bottom rounded control sheet
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14,
                  child: SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _waDock.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _WhatsAppControlButton(
                            icon: c.speakerOn
                                ? Icons.volume_up_rounded
                                : Icons.volume_down_rounded,
                            active: c.speakerOn,
                            onTap: c.toggleSpeaker,
                          ),
                          if (c.isVideo)
                            _WhatsAppControlButton(
                              icon: c.cameraEnabled
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_off_rounded,
                              active: !c.cameraEnabled,
                              onTap: c.toggleCamera,
                            ),
                          _WhatsAppControlButton(
                            icon: c.muted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            active: c.muted,
                            onTap: c.toggleMute,
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: () async {
                              await c.hangUp();
                              if (context.mounted &&
                                  Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                            },
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: const BoxDecoration(
                                color: _waEndRed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.call_end_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WhatsAppControlButton extends StatelessWidget {
  const _WhatsAppControlButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: active ? const Color(0xFF111B21) : Colors.white,
          size: 24,
        ),
      ),
    );
  }
}
