import 'package:audioplayers/audioplayers.dart';

/// Plays looped outgoing ringback tone (caller) and incoming call ringtone
/// (callee) using bundled local WAV assets — zero network/copyright dependency.
class RingtoneService {
  RingtoneService._();

  static final AudioPlayer _player = AudioPlayer();
  static String? _activeAsset;

  static Future<void> startRingback() => _playLoop('audio/ringback.wav');

  static Future<void> startIncomingRingtone() =>
      _playLoop('audio/ringtone.wav');

  static Future<void> _playLoop(String assetPath) async {
    if (_activeAsset == assetPath) return;
    await stop();
    _activeAsset = assetPath;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1.0);
      await _player.play(AssetSource(assetPath));
    } catch (_) {
      _activeAsset = null;
    }
  }

  static Future<void> stop() async {
    _activeAsset = null;
    try {
      await _player.stop();
    } catch (_) {}
  }
}
