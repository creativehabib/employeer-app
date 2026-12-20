import 'package:cloud_firestore/cloud_firestore.dart';

enum CallStatus {
  ringing('ringing'),
  accepted('accepted'),
  rejected('rejected'),
  ended('ended'),
  missed('missed');

  const CallStatus(this.value);
  final String value;

  static CallStatus fromString(String? raw) {
    return CallStatus.values.firstWhere(
      (s) => s.value == raw,
      orElse: () => CallStatus.ended,
    );
  }
}

class CallSession {
  const CallSession({
    required this.callId,
    required this.callerId,
    required this.calleeId,
    required this.callerName,
    required this.calleeName,
    this.callerPhoto,
    this.calleePhoto,
    required this.isVideo,
    required this.status,
    this.offer,
    this.answer,
    this.createdAt,
    this.updatedAt,
  });

  final String callId;
  final String callerId;
  final String calleeId;
  final String callerName;
  final String calleeName;
  final String? callerPhoto;
  final String? calleePhoto;
  final bool isVideo;
  final CallStatus status;
  final Map<String, dynamic>? offer;
  final Map<String, dynamic>? answer;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String peerNameFor(String myUid) =>
      callerId == myUid ? calleeName : callerName;

  String? peerPhotoFor(String myUid) =>
      callerId == myUid ? calleePhoto : callerPhoto;

  bool get isTerminal =>
      status == CallStatus.rejected ||
      status == CallStatus.ended ||
      status == CallStatus.missed;

  factory CallSession.fromMap(String id, Map<String, dynamic> map) {
    return CallSession(
      callId: id,
      callerId: (map['callerId'] as String?) ?? '',
      calleeId: (map['calleeId'] as String?) ?? '',
      callerName: (map['callerName'] as String?) ?? '',
      calleeName: (map['calleeName'] as String?) ?? '',
      callerPhoto: map['callerPhoto'] as String?,
      calleePhoto: map['calleePhoto'] as String?,
      isVideo: (map['isVideo'] as bool?) ?? false,
      status: CallStatus.fromString(map['status'] as String?),
      offer: map['offer'] is Map
          ? Map<String, dynamic>.from(map['offer'] as Map)
          : null,
      answer: map['answer'] is Map
          ? Map<String, dynamic>.from(map['answer'] as Map)
          : null,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
