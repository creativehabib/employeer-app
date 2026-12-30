import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'package:employeer_app/data/services/call_service.dart';
import 'package:employeer_app/data/services/push_notification_service.dart';
import 'package:employeer_app/data/services/ringtone_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';

class CallController extends ChangeNotifier {
  CallController({
    required this.myUid,
    required this.myName,
    this.myPhoto,
    required this.peerUid,
    required this.peerName,
    this.peerPhoto,
    required this.isVideo,
    this.incomingSession,
  });

  final String myUid;
  final String myName;
  final String? myPhoto;
  final String peerUid;
  final String peerName;
  final String? peerPhoto;
  final bool isVideo;
  final CallSession? incomingSession;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  StreamSubscription<CallSession?>? _callSub;
  StreamSubscription<List<RTCIceCandidate>>? _candidatesSub;
  Timer? _durationTimer;
  Timer? _ringTimeoutTimer;

  String? _callId;
  CallStatus _status = CallStatus.ringing;
  RTCIceConnectionState _iceState =
      RTCIceConnectionState.RTCIceConnectionStateNew;
  String? _errorMessage;
  bool _disposed = false;
  bool _remoteDescSet = false;
  bool _muted = false;
  bool _speakerOn = true;
  bool _cameraEnabled = true;
  bool _hasRemoteVideo = false;
  bool _mediaConnected = false;
  int _elapsedSeconds = 0;
  final List<RTCIceCandidate> _pendingIce = [];

  CallStatus get status => _status;
  RTCIceConnectionState get iceState => _iceState;
  String? get errorMessage => _errorMessage;
  bool get muted => _muted;
  bool get speakerOn => _speakerOn;
  bool get cameraEnabled => _cameraEnabled;
  bool get hasRemoteVideo => _hasRemoteVideo;
  bool get mediaConnected => _mediaConnected;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isIncoming => incomingSession != null;

  String get formattedDuration {
    final m = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> initialize() async {
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();

      final granted = await CallService.ensurePermissions(isVideo: isVideo);
      if (!granted) {
        _errorMessage = 'Microphone/Camera permission is required.';
        _status = CallStatus.ended;
        _safeNotify();
        return;
      }

      _speakerOn = isVideo;
      _cameraEnabled = isVideo;

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': isVideo
            ? {
                'facingMode': 'user',
                'width': {'ideal': 640},
                'height': {'ideal': 480},
                'frameRate': {'ideal': 24},
              }
            : false,
      });
      for (final track in _localStream!.getAudioTracks()) {
        track.enabled = true;
      }
      localRenderer.srcObject = _localStream;

      // Stop ringtone before configuring WebRTC audio routing on incoming calls.
      if (incomingSession != null) {
        await RingtoneService.stop();
      }

      if (!kIsWeb) {
        try {
          await Helper.setSpeakerphoneOn(_speakerOn);
        } catch (_) {}
      }

      final rtcConfig = await CallService.loadRtcConfiguration();
      _pc = await createPeerConnection(rtcConfig);

      for (final track in _localStream!.getTracks()) {
        await _pc!.addTrack(track, _localStream!);
      }

      _pc!.onTrack = (RTCTrackEvent event) async {
        event.track.enabled = true;
        if (event.streams.isNotEmpty) {
          _remoteStream = event.streams.first;
        } else {
          _remoteStream ??= await createLocalMediaStream('remote_stream');
          await _remoteStream!.addTrack(event.track);
        }
        remoteRenderer.srcObject = _remoteStream;
        if (event.track.kind == 'video') {
          _hasRemoteVideo = true;
        }
        _safeNotify();
      };

      _pc!.onAddStream = (MediaStream stream) {
        _remoteStream = stream;
        remoteRenderer.srcObject = stream;
        if (stream.getVideoTracks().isNotEmpty) {
          _hasRemoteVideo = true;
        }
        _safeNotify();
      };

      _pc!.onIceConnectionState = (RTCIceConnectionState state) async {
        _iceState = state;
        if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
          _mediaConnected = true;
          await RingtoneService.stop();
          if (!kIsWeb) {
            try {
              await Helper.setSpeakerphoneOn(_speakerOn);
            } catch (_) {}
          }
          _startTimerIfNeeded();
        } else if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
          _mediaConnected = false;
        }
        _safeNotify();
      };

      _pc!.onConnectionState = (RTCPeerConnectionState state) async {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _mediaConnected = true;
          await RingtoneService.stop();
          if (!kIsWeb) {
            try {
              await Helper.setSpeakerphoneOn(_speakerOn);
            } catch (_) {}
          }
          _startTimerIfNeeded();
          _safeNotify();
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          if (!_disposed && !_status.isTerminal) {
            hangUp();
          }
        }
      };

      if (incomingSession != null) {
        await _answerIncoming(incomingSession!);
      } else {
        await _startOutgoing();
      }
    } catch (e) {
      _errorMessage = e.toString();
      _status = CallStatus.ended;
      _safeNotify();
    }
  }

  Future<void> _startOutgoing() async {
    final queuedLocalIce = <RTCIceCandidate>[];
    _pc!.onIceCandidate = (RTCIceCandidate candidate) {
      if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
      if (_callId != null) {
        CallService.addIceCandidate(
          callId: _callId!,
          isCaller: true,
          candidate: candidate,
        );
      } else {
        queuedLocalIce.add(candidate);
      }
    };

    final offer = await _pc!.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await _pc!.setLocalDescription(offer);

    _callId = await CallService.createCallDoc(
      callerId: myUid,
      calleeId: peerUid,
      callerName: myName,
      calleeName: peerName,
      callerPhoto: myPhoto,
      calleePhoto: peerPhoto,
      isVideo: isVideo,
      offer: offer,
    );

    for (final c in queuedLocalIce) {
      await CallService.addIceCandidate(
        callId: _callId!,
        isCaller: true,
        candidate: c,
      );
    }

    _ringTimeoutTimer = Timer(const Duration(seconds: 45), () {
      if (_status == CallStatus.ringing && !_disposed) {
        _endWithStatus(CallStatus.missed);
      }
    });

    _callSub = CallService.watchCall(_callId!).listen((session) async {
      if (session == null || _disposed) return;
      _status = session.status;

      if (!_remoteDescSet && session.answer != null) {
        final sdp = session.answer!['sdp'] as String?;
        final type = session.answer!['type'] as String?;
        if (sdp != null && sdp.isNotEmpty) {
          _remoteDescSet = true;
          await _pc!.setRemoteDescription(RTCSessionDescription(sdp, type));
          await _flushPendingIce();
        }
      }

      if (session.status == CallStatus.accepted) {
        _ringTimeoutTimer?.cancel();
        await RingtoneService.stop();
        if (!kIsWeb) {
          try {
            await Helper.setSpeakerphoneOn(_speakerOn);
          } catch (_) {}
        }
      } else if (session.isTerminal) {
        _ringTimeoutTimer?.cancel();
        _durationTimer?.cancel();
      }
      _safeNotify();
    });

    _candidatesSub =
        CallService.watchRemoteCandidates(
          callId: _callId!,
          watchCallerCandidates: false,
        ).listen((candidates) async {
          for (final c in candidates) {
            await _addRemoteIce(c);
          }
        });

    _safeNotify();
  }

  Future<void> _answerIncoming(CallSession session) async {
    _callId = session.callId;
    _pc!.onIceCandidate = (RTCIceCandidate candidate) {
      if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
      CallService.addIceCandidate(
        callId: _callId!,
        isCaller: false,
        candidate: candidate,
      );
    };

    final offer = session.offer;
    if (offer == null || offer['sdp'] == null) {
      throw StateError('Invalid call offer.');
    }

    await _pc!.setRemoteDescription(
      RTCSessionDescription(
        offer['sdp'] as String,
        (offer['type'] as String?) ?? 'offer',
      ),
    );
    _remoteDescSet = true;

    final answer = await _pc!.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': isVideo,
    });
    await _pc!.setLocalDescription(answer);
    await CallService.submitAnswer(callId: _callId!, answer: answer);
    _status = CallStatus.accepted;

    _candidatesSub =
        CallService.watchRemoteCandidates(
          callId: _callId!,
          watchCallerCandidates: true,
        ).listen((candidates) async {
          for (final c in candidates) {
            await _addRemoteIce(c);
          }
        });

    _callSub = CallService.watchCall(_callId!).listen((updated) {
      if (updated == null || _disposed) return;
      _status = updated.status;
      if (updated.isTerminal) {
        _durationTimer?.cancel();
      }
      _safeNotify();
    });

    await _flushPendingIce();
    _safeNotify();
  }

  Future<void> _addRemoteIce(RTCIceCandidate candidate) async {
    if (_pc == null || _disposed) return;
    if (!_remoteDescSet) {
      _pendingIce.add(candidate);
      return;
    }
    try {
      await _pc!.addCandidate(candidate);
    } catch (_) {}
  }

  Future<void> _flushPendingIce() async {
    for (final c in _pendingIce) {
      try {
        await _pc?.addCandidate(c);
      } catch (_) {}
    }
    _pendingIce.clear();
  }

  void _startTimerIfNeeded() {
    if (_durationTimer != null) return;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _elapsedSeconds++;
      _safeNotify();
    });
  }

  void toggleMute() {
    _muted = !_muted;
    for (final track in _localStream?.getAudioTracks() ?? const []) {
      track.enabled = !_muted;
    }
    _safeNotify();
  }

  Future<void> toggleSpeaker() async {
    _speakerOn = !_speakerOn;
    if (!kIsWeb) {
      try {
        await Helper.setSpeakerphoneOn(_speakerOn);
      } catch (_) {}
    }
    _safeNotify();
  }

  void toggleCamera() {
    if (!isVideo) return;
    _cameraEnabled = !_cameraEnabled;
    for (final track in _localStream?.getVideoTracks() ?? const []) {
      track.enabled = _cameraEnabled;
    }
    _safeNotify();
  }

  Future<void> switchCamera() async {
    if (!isVideo) return;
    final videoTracks = _localStream?.getVideoTracks() ?? const [];
    if (videoTracks.isEmpty) return;
    try {
      await Helper.switchCamera(videoTracks.first);
    } catch (_) {}
  }

  Future<void> hangUp() async {
    await _endWithStatus(CallStatus.ended);
  }

  Future<void> _endWithStatus(CallStatus nextStatus) async {
    _ringTimeoutTimer?.cancel();
    _durationTimer?.cancel();
    await PushNotificationService.clearPendingAndActiveCalls(_callId);
    if (!_status.isTerminal) {
      _status = nextStatus;
      if (_callId != null) {
        await CallService.updateStatus(_callId!, nextStatus);
      }
    }
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ringTimeoutTimer?.cancel();
    _durationTimer?.cancel();
    _callSub?.cancel();
    _candidatesSub?.cancel();
    if (!_status.isTerminal && _callId != null) {
      _status = CallStatus.ended;
      unawaited(CallService.updateStatus(_callId!, CallStatus.ended));
      unawaited(PushNotificationService.clearPendingAndActiveCalls(_callId));
    }
    for (final track in _localStream?.getTracks() ?? const []) {
      track.stop();
    }
    _localStream?.dispose();
    _remoteStream?.dispose();
    _pc?.close();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}

extension on CallStatus {
  bool get isTerminal =>
      this == CallStatus.rejected ||
      this == CallStatus.ended ||
      this == CallStatus.missed;
}
