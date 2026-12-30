import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:employeer_app/data/services/push_notification_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';

class CallService {
  static const String callsCollection = 'calls';

  static const Map<String, dynamic> rtcConfiguration = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
          'stun:stun3.l.google.com:19302',
          'stun:stun4.l.google.com:19302',
        ],
      },
    ],
    'iceCandidatePoolSize': 10,
    'sdpSemantics': 'unified-plan',
  };

  /// Loads WebRTC ICE server config, merging optional TURN servers from
  /// Firestore `app_config/webrtc` (`iceServers` list) if configured so calls
  /// work reliably across strict mobile-data NAT networks without rebuilding.
  static Future<Map<String, dynamic>> loadRtcConfiguration() async {
    final baseServers = List<Map<String, dynamic>>.from(
      (rtcConfiguration['iceServers'] as List).map(
        (e) => Map<String, dynamic>.from(e as Map),
      ),
    );
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('webrtc')
          .get();
      final data = doc.data();
      final extra = data?['iceServers'];
      if (extra is List) {
        for (final item in extra) {
          if (item is Map) {
            baseServers.add(Map<String, dynamic>.from(item));
          }
        }
      }
    } catch (_) {
      // Fallback gracefully to default STUN servers.
    }
    return {
      'iceServers': baseServers,
      'iceCandidatePoolSize': 10,
      'sdpSemantics': 'unified-plan',
    };
  }

  static CollectionReference<Map<String, dynamic>>? _callsRef() {
    try {
      return FirebaseFirestore.instance.collection(callsCollection);
    } catch (_) {
      return null;
    }
  }

  /// Requests microphone (and camera for video calls) runtime permissions.
  static Future<bool> ensurePermissions({required bool isVideo}) async {
    if (kIsWeb) return true;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) return false;
    if (isVideo) {
      final cam = await Permission.camera.request();
      if (!cam.isGranted) return false;
    }
    return true;
  }

  /// Watches for an active incoming call addressed to [myUid].
  static Stream<CallSession?> watchIncomingCall(String myUid) {
    final ref = _callsRef();
    if (ref == null || myUid.trim().isEmpty) {
      return const Stream<CallSession?>.empty();
    }
    return ref
        .where('calleeId', isEqualTo: myUid)
        .where('status', isEqualTo: CallStatus.ringing.value)
        .snapshots()
        .map((snap) {
          if (snap.docs.isEmpty) return null;
          final now = DateTime.now();
          final sessions =
              snap.docs.map((d) => CallSession.fromMap(d.id, d.data())).where((
                s,
              ) {
                final created = s.createdAt;
                if (created == null) return true;
                return now.difference(created).inSeconds.abs() <= 90;
              }).toList()..sort((a, b) {
                final ta =
                    a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                final tb =
                    b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                return tb.compareTo(ta);
              });
          return sessions.isEmpty ? null : sessions.first;
        })
        .handleError((_) {});
  }

  static Stream<CallSession?> watchCall(String callId) {
    final ref = _callsRef();
    if (ref == null || callId.isEmpty) {
      return const Stream<CallSession?>.empty();
    }
    return ref.doc(callId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return CallSession.fromMap(doc.id, data);
    });
  }

  static Future<String> createCallDoc({
    required String callerId,
    required String calleeId,
    required String callerName,
    required String calleeName,
    String? callerPhoto,
    String? calleePhoto,
    required bool isVideo,
    required RTCSessionDescription offer,
  }) async {
    final ref = _callsRef();
    if (ref == null) {
      throw StateError('Cloud service is not initialized.');
    }
    final doc = ref.doc();
    await doc.set({
      'callerId': callerId,
      'calleeId': calleeId,
      'callerName': callerName,
      'calleeName': calleeName,
      if (callerPhoto != null && callerPhoto.isNotEmpty)
        'callerPhoto': callerPhoto,
      if (calleePhoto != null && calleePhoto.isNotEmpty)
        'calleePhoto': calleePhoto,
      'isVideo': isVideo,
      'status': CallStatus.ringing.value,
      'offer': {'sdp': offer.sdp ?? '', 'type': offer.type ?? 'offer'},
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final safePushPhoto =
        (callerPhoto != null &&
            (callerPhoto.startsWith('https://') ||
                callerPhoto.startsWith('http://')) &&
            callerPhoto.length <= 500)
        ? callerPhoto
        : '';
    unawaited(
      PushNotificationService.dispatchPush({
        'type': 'incoming_call',
        'targetUid': calleeId,
        'callId': doc.id,
        'callerName': callerName,
        'callerPhoto': safePushPhoto,
        'isVideo': isVideo,
      }),
    );
    return doc.id;
  }

  static Future<void> submitAnswer({
    required String callId,
    required RTCSessionDescription answer,
  }) async {
    final ref = _callsRef();
    if (ref == null) return;
    await ref.doc(callId).update({
      'status': CallStatus.accepted.value,
      'answer': {'sdp': answer.sdp ?? '', 'type': answer.type ?? 'answer'},
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<CallSession?> getCallById(String callId) async {
    final ref = _callsRef();
    if (ref == null || callId.isEmpty) return null;
    try {
      final doc = await ref.doc(callId).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return CallSession.fromMap(doc.id, data);
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateStatus(String callId, CallStatus status) async {
    final ref = _callsRef();
    if (ref == null || callId.isEmpty) return;
    try {
      await ref.doc(callId).update({
        'status': status.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Ignore if already deleted or closed.
    }
  }

  static Future<void> addIceCandidate({
    required String callId,
    required bool isCaller,
    required RTCIceCandidate candidate,
  }) async {
    final ref = _callsRef();
    if (ref == null || callId.isEmpty) return;
    final sub = isCaller ? 'callerCandidates' : 'calleeCandidates';
    await ref.doc(callId).collection(sub).add({
      'candidate': candidate.candidate ?? '',
      'sdpMid': candidate.sdpMid,
      'sdpMLineIndex': candidate.sdpMLineIndex ?? 0,
    });
  }

  static Stream<List<RTCIceCandidate>> watchRemoteCandidates({
    required String callId,
    required bool watchCallerCandidates,
  }) {
    final ref = _callsRef();
    if (ref == null || callId.isEmpty) {
      return const Stream<List<RTCIceCandidate>>.empty();
    }
    final sub = watchCallerCandidates ? 'callerCandidates' : 'calleeCandidates';
    return ref.doc(callId).collection(sub).snapshots().map((snap) {
      return snap.docChanges
          .where((c) => c.type == DocumentChangeType.added)
          .map((c) => c.doc.data())
          .whereType<Map<String, dynamic>>()
          .map(
            (d) => RTCIceCandidate(
              d['candidate'] as String?,
              d['sdpMid'] as String?,
              d['sdpMLineIndex'] as int?,
            ),
          )
          .toList();
    });
  }

  /// Loads recent outgoing and incoming call history for [myUid].
  static Future<List<CallSession>> fetchCallHistory(String myUid) async {
    final ref = _callsRef();
    if (ref == null || myUid.trim().isEmpty) return const [];
    try {
      final results = await Future.wait([
        ref.where('callerId', isEqualTo: myUid).limit(30).get(),
        ref.where('calleeId', isEqualTo: myUid).limit(30).get(),
      ]);
      final byId = <String, CallSession>{};
      for (final snap in results) {
        for (final doc in snap.docs) {
          byId[doc.id] = CallSession.fromMap(doc.id, doc.data());
        }
      }
      final list = byId.values.toList()
        ..sort((a, b) {
          final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tb.compareTo(ta);
        });
      return list;
    } catch (_) {
      return const [];
    }
  }
}
