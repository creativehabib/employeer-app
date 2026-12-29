import 'package:audioplayers/audioplayers.dart';

/// Plays looped outgoing ringback tone (caller) and incoming call ringtone
/// (callee) using bundled local WAV assets — zero network/copyright dependency.
/// Properly releases audio focus when stopped so WebRTC voice/video audio
/// routes cleanly on Android.
class RingtoneService {
  RingtoneService._();

  static AudioPlayer? _player;
  static String? _activeAsset;

  static Future<void> startRingback() =>
      _playLoop('audio/ringback.wav', isRingtone: false);

  static Future<void> startIncomingRingtone() =>
      _playLoop('audio/ringtone.wav', isRingtone: true);

  static Future<void> _playLoop(
    String assetPath, {
    required bool isRingtone,
  }) async {
    if (_activeAsset == assetPath) return;
    await stop();
    _activeAsset = assetPath;
    try {
      final player = AudioPlayer();
      _player = player;
      await player.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: isRingtone
                ? AndroidContentType.sonification
                : AndroidContentType.speech,
            usageType: isRingtone
                ? AndroidUsageType.notificationRingtone
                : AndroidUsageType.voiceCommunicationSignalling,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
        ),
      );
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1.0);
      await player.play(AssetSource(assetPath));
    } catch (_) {
      _activeAsset = null;
    }
  }

  static Future<void> stop() async {
    _activeAsset = null;
    final player = _player;
    _player = null;
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.release();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }
}
