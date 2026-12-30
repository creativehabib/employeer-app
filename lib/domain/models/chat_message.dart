import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.createdAt,
    this.replyToId,
    this.replyToSender,
    this.replyToText,
    this.isDeleted = false,
    this.isForwarded = false,
    this.messageType = 'text',
    this.audioBase64,
    this.audioDurationSec,
    this.mediaBase64,
    this.fileName,
    this.fileSize,
    this.mimeType,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;
  final String? replyToId;
  final String? replyToSender;
  final String? replyToText;
  final bool isDeleted;
  final bool isForwarded;
  final String messageType;
  final String? audioBase64;
  final int? audioDurationSec;
  final String? mediaBase64;
  final String? fileName;
  final int? fileSize;
  final String? mimeType;

  bool get isVoice =>
      messageType == 'voice' &&
      audioBase64 != null &&
      audioBase64!.isNotEmpty &&
      !isDeleted;

  bool get isImage =>
      messageType == 'image' &&
      mediaBase64 != null &&
      mediaBase64!.isNotEmpty &&
      !isDeleted;

  bool get isFile =>
      messageType == 'file' &&
      mediaBase64 != null &&
      mediaBase64!.isNotEmpty &&
      !isDeleted;

  bool get hasReply =>
      replyToText != null && replyToText!.trim().isNotEmpty && !isDeleted;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    return ChatMessage(
      id: id,
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      createdAt: _parseTime(map['createdAt']),
      replyToId: map['replyToId'] as String?,
      replyToSender: map['replyToSender'] as String?,
      replyToText: map['replyToText'] as String?,
      isDeleted: (map['isDeleted'] as bool?) ?? false,
      isForwarded: (map['isForwarded'] as bool?) ?? false,
      messageType: (map['messageType'] as String?) ?? 'text',
      audioBase64: map['audioBase64'] as String?,
      audioDurationSec: (map['audioDurationSec'] as num?)?.toInt(),
      mediaBase64: map['mediaBase64'] as String?,
      fileName: map['fileName'] as String?,
      fileSize: (map['fileSize'] as num?)?.toInt(),
      mimeType: map['mimeType'] as String?,
    );
  }

  static DateTime? _parseTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

class ChatThread {
  const ChatThread({
    required this.chatId,
    required this.participants,
    required this.participantNames,
    required this.participantPhotos,
    required this.lastMessage,
    required this.lastSenderId,
    this.updatedAt,
    this.lastReadBy = const {},
    this.typingBy = const {},
  });

  final String chatId;
  final List<String> participants;
  final Map<String, String> participantNames;
  final Map<String, String> participantPhotos;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? updatedAt;
  final Map<String, DateTime> lastReadBy;
  final Map<String, bool> typingBy;

  static String chatIdFor(String uidA, String uidB) {
    final ids = [uidA.trim(), uidB.trim()]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  String peerUidFor(String myUid) {
    for (final id in participants) {
      if (id != myUid) return id;
    }
    return '';
  }

  factory ChatThread.fromMap(String id, Map<String, dynamic> map) {
    final namesRaw = map['participantNames'];
    final photosRaw = map['participantPhotos'];
    final participantsRaw = map['participants'];
    final readByRaw = map['lastReadBy'];
    final readBy = <String, DateTime>{};
    if (readByRaw is Map) {
      readByRaw.forEach((k, v) {
        final dt = ChatMessage._parseTime(v);
        if (dt != null) readBy[k.toString()] = dt;
      });
    }
    final typingRaw = map['typingBy'];
    final typingBy = <String, bool>{};
    if (typingRaw is Map) {
      typingRaw.forEach((k, v) {
        if (v is bool) typingBy[k.toString()] = v;
      });
    }

    return ChatThread(
      chatId: id,
      participants: participantsRaw is List
          ? participantsRaw.map((e) => e.toString()).toList()
          : const [],
      participantNames: namesRaw is Map
          ? namesRaw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''))
          : const {},
      participantPhotos: photosRaw is Map
          ? photosRaw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''))
          : const {},
      lastMessage: (map['lastMessage'] as String?) ?? '',
      lastSenderId: (map['lastSenderId'] as String?) ?? '',
      updatedAt: ChatMessage._parseTime(map['updatedAt']),
      lastReadBy: readBy,
      typingBy: typingBy,
    );
  }
}
