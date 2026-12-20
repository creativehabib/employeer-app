import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// WhatsApp-style voice message bubble with Play/Pause, progress bar,
/// duration label, and local file caching so replays never re-decode.
class VoiceMessageBubble extends StatefulWidget {
  const VoiceMessageBubble({
    super.key,
    required this.messageId,
    required this.audioBase64,
    required this.durationSec,
    required this.isMine,
    required this.isDark,
  });

  final String messageId;
  final String audioBase64;
  final int durationSec;
  final bool isMine;
  final bool isDark;

  @override
  State<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends State<VoiceMessageBubble> {
  static const Color _waEmerald = Color(0xFF00A884);

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;

  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _duration = Duration(seconds: widget.durationSec);
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<String> _ensureLocalFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/voice_notes');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final safeId = widget.messageId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${folder.path}/$safeId.m4a');
    if (!await file.exists()) {
      final bytes = base64Decode(widget.audioBase64);
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }

  Future<void> _togglePlay() async {
    if (_loading) return;
    if (_playing) {
      await _player?.pause();
      return;
    }

    setState(() => _loading = true);
    try {
      if (_player == null) {
        final player = AudioPlayer();
        _player = player;
        _stateSub = player.onPlayerStateChanged.listen((s) {
          if (!mounted) return;
          setState(() {
            _playing = s == PlayerState.playing;
            if (s == PlayerState.completed) {
              _position = Duration.zero;
            }
          });
        });
        _posSub = player.onPositionChanged.listen((p) {
          if (mounted) setState(() => _position = p);
        });
        _durSub = player.onDurationChanged.listen((d) {
          if (mounted && d.inMilliseconds > 0) {
            setState(() => _duration = d);
          }
        });
      }
      final path = await _ensureLocalFile();
      await _player!.play(DeviceFileSource(path));
    } catch (_) {
      // Ignore playback error gracefully on unsupported environments.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _format(Duration d) {
    final secs = d.inSeconds;
    final m = (secs ~/ 60).toString();
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;
    final currentMs = _position.inMilliseconds.toDouble().clamp(0.0, totalMs);
    final labelColor = widget.isDark ? Colors.white70 : const Color(0xFF54656F);

    return SizedBox(
      width: 215,
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _togglePlay,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _waEmerald.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _waEmerald,
                      ),
                    )
                  : Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: _waEmerald,
                      size: 24,
                    ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                    activeTrackColor: _waEmerald,
                    inactiveTrackColor: _waEmerald.withValues(alpha: 0.25),
                    thumbColor: _waEmerald,
                  ),
                  child: Slider(
                    value: currentMs,
                    max: totalMs,
                    onChanged: (v) async {
                      await _player?.seek(Duration(milliseconds: v.round()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    _playing ? _format(_position) : _format(_duration),
                    style: TextStyle(fontSize: 10.5, color: labelColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.mic_rounded, size: 16, color: _waEmerald),
        ],
      ),
    );
  }
}
