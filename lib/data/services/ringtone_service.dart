import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Plays the phone's own default system ringtone on Android for incoming calls
/// (falling back to the bundled WAV chime if unavailable), and a subtle looped
/// ringback tone for outgoing calls. Properly releases audio focus on stop so
/// WebRTC voice/video audio routes cleanly.
class RingtoneService {
  RingtoneService._();

  static const MethodChannel _ringtoneChannel = MethodChannel(
    'com.example.employeer_app/ringtone',
  );

  static AudioPlayer? _player;
  static String? _activeAsset;
  static bool _nativeRingtoneActive = false;

  static Future<void> startRingback() =>
      _playLoop('audio/ringback.wav', isRingtone: false);

  static Future<void> startIncomingRingtone() async {
    if (_nativeRingtoneActive) return;
    await stop();
    try {
      final started = await _ringtoneChannel.invokeMethod<bool>(
        'startDefaultRingtone',
      );
      if (started == true) {
        _nativeRingtoneActive = true;
        return;
      }
    } catch (_) {
      // Fallback to bundled chime on non-Android platforms or errors.
    }
    await _playLoop('audio/ringtone.wav', isRingtone: true);
  }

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
    if (_nativeRingtoneActive) {
      _nativeRingtoneActive = false;
      try {
        await _ringtoneChannel.invokeMethod<bool>('stopDefaultRingtone');
      } catch (_) {}
    }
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
