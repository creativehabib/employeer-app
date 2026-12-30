import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/services/push_notification_service.dart';
import 'package:employeer_app/domain/models/chat_message.dart';

class ChatService {
  static const String chatsCollection = 'chats';
  static const String _cachePrefix = 'local_chat_messages_v1_';
  static const String _hiddenPrefix = 'local_chat_hidden_v1_';
  static const String _starredPrefix = 'local_chat_starred_v1_';
  static const String _reactionsPrefix = 'local_chat_reactions_v1_';
  static const String _lastReadPrefix = 'local_chat_last_read_v1_';

  static Future<Map<String, String>> loadReactions(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_reactionsPrefix$chatId');
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveReactions(
    String chatId,
    Map<String, String> reactions,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_reactionsPrefix$chatId', jsonEncode(reactions));
    } catch (_) {}
  }

  static const String _use24HourKey = 'community_use_24_hour_v1';
  static const int _maxCachedPerChat = 200;

  static Future<Set<String>> loadStarredMessageIds(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('$_starredPrefix$chatId');
      return list == null ? <String>{} : list.toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static Future<void> saveStarredMessageIds(
    String chatId,
    Set<String> ids,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('$_starredPrefix$chatId', ids.toList());
    } catch (_) {}
  }

  static Future<bool> loadUse24Hour() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_use24HourKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveUse24Hour(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_use24HourKey, value);
    } catch (_) {}
  }

  static Future<int> clearAllLocalChatCaches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith(_cachePrefix))
          .toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
      return keys.length;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> markChatRead(String chatId, {DateTime? at}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = (at ?? DateTime.now()).millisecondsSinceEpoch;
      await prefs.setInt('$_lastReadPrefix$chatId', ms);
    } catch (_) {}
  }

  static Future<int> loadChatLastReadMs(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt('$_lastReadPrefix$chatId') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<Map<String, int>> loadLastReadMap(
    Iterable<String> chatIds,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = <String, int>{};
      for (final id in chatIds) {
        final ms = prefs.getInt('$_lastReadPrefix$id');
        if (ms != null) {
          map[id] = ms;
        }
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  static Future<Set<String>> loadHiddenMessageIds(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('$_hiddenPrefix$chatId');
      return list == null ? <String>{} : list.toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static Future<void> hideMessageLocally(
    String chatId,
    String messageId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = (prefs.getStringList('$_hiddenPrefix$chatId') ?? [])
          .toSet();
      current.add(messageId);
      await prefs.setStringList('$_hiddenPrefix$chatId', current.toList());
    } catch (_) {}
  }

  static Future<List<ChatMessage>> loadCachedMessages(String chatId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_cachePrefix$chatId');
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<Map>().map((m) {
        final map = Map<String, dynamic>.from(m);
        final ms = map['createdAtMs'];
        return ChatMessage(
          id: (map['id'] as String?) ?? '',
          senderId: (map['senderId'] as String?) ?? '',
          senderName: (map['senderName'] as String?) ?? '',
          text: (map['text'] as String?) ?? '',
          createdAt: ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null,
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
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveCachedMessages(
    String chatId,
    List<ChatMessage> messages,
  ) async {
    try {
      final trimmed = messages.length > _maxCachedPerChat
          ? messages.sublist(messages.length - _maxCachedPerChat)
          : messages;
      final payload = trimmed
          .map(
            (m) => {
              'id': m.id,
              'senderId': m.senderId,
              'senderName': m.senderName,
              'text': m.text,
              'createdAtMs': m.createdAt?.millisecondsSinceEpoch,
              if (m.replyToId != null) 'replyToId': m.replyToId,
              if (m.replyToSender != null) 'replyToSender': m.replyToSender,
              if (m.replyToText != null) 'replyToText': m.replyToText,
              if (m.isDeleted) 'isDeleted': true,
              if (m.isForwarded) 'isForwarded': true,
              if (m.messageType != 'text') 'messageType': m.messageType,
              if (m.audioBase64 != null) 'audioBase64': m.audioBase64,
              if (m.audioDurationSec != null)
                'audioDurationSec': m.audioDurationSec,
              if (m.mediaBase64 != null) 'mediaBase64': m.mediaBase64,
              if (m.fileName != null) 'fileName': m.fileName,
              if (m.fileSize != null) 'fileSize': m.fileSize,
              if (m.mimeType != null) 'mimeType': m.mimeType,
            },
          )
          .toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_cachePrefix$chatId', jsonEncode(payload));
    } catch (_) {}
  }

  static CollectionReference<Map<String, dynamic>>? _chatsRef() {
    try {
      return FirebaseFirestore.instance.collection(chatsCollection);
    } catch (_) {
      return null;
    }
  }

  static Stream<List<ChatThread>> watchMyThreads(String myUid) {
    final ref = _chatsRef();
    if (ref == null || myUid.trim().isEmpty) {
      return const Stream<List<ChatThread>>.empty();
    }
    return ref
        .where('participants', arrayContains: myUid)
        .snapshots()
        .map((snap) {
          final list =
              snap.docs.map((d) => ChatThread.fromMap(d.id, d.data())).toList()
                ..sort((a, b) {
                  final ta =
                      a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final tb =
                      b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return tb.compareTo(ta);
                });
          return list;
        })
        .handleError((_) {});
  }

  static Stream<List<ChatMessage>> watchMessages(String chatId) {
    final ref = _chatsRef();
    if (ref == null || chatId.trim().isEmpty) {
      return Stream.value(const <ChatMessage>[]);
    }
    return ref
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .limit(200)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList();
          saveCachedMessages(chatId, list);
          return list;
        })
        .handleError((_) {
          // Listener may fail before the parent thread exists; handled in UI.
        });
  }

  /// Checks whether the 1-to-1 chat thread document exists yet.
  static Future<bool> threadExists(String chatId) async {
    final ref = _chatsRef();
    if (ref == null || chatId.trim().isEmpty) return false;
    try {
      final doc = await ref.doc(chatId).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  static Future<void> sendMessage({
    required String myUid,
    required String myName,
    String? myPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
    required String text,
    ChatMessage? replyTo,
    bool isForwarded = false,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final ref = _chatsRef();
    if (ref == null) {
      throw StateError('Cloud service is not initialized.');
    }
    final chatId = ChatThread.chatIdFor(myUid, peerUid);
    final participants = [myUid, peerUid]..sort();
    final preview = clean.length > 900 ? '${clean.substring(0, 900)}…' : clean;

    final threadDoc = ref.doc(chatId);
    final msgDoc = threadDoc.collection('messages').doc();

    final msgPayload = <String, dynamic>{
      'senderId': myUid,
      'senderName': myName,
      'text': clean.length > 2000 ? clean.substring(0, 2000) : clean,
      'createdAt': FieldValue.serverTimestamp(),
      if (isForwarded) 'isForwarded': true,
      if (replyTo != null && !replyTo.isDeleted) ...{
        'replyToId': replyTo.id,
        'replyToSender': replyTo.senderName,
        'replyToText': replyTo.text.length > 300
            ? '${replyTo.text.substring(0, 300)}…'
            : replyTo.text,
      },
    };

    final batch = FirebaseFirestore.instance.batch();
    batch.set(threadDoc, {
      'participants': participants,
      'participantNames': {myUid: myName, peerUid: peerName},
      'participantPhotos': {myUid: myPhoto ?? '', peerUid: peerPhoto ?? ''},
      'lastMessage': preview,
      'lastSenderId': myUid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(msgDoc, msgPayload);
    await batch.commit();
    unawaited(
      PushNotificationService.dispatchPush({
        'type': 'chat_message',
        'targetUid': peerUid,
        'chatId': chatId,
        'senderName': myName,
        'preview': clean.length > 140 ? '${clean.substring(0, 140)}…' : clean,
      }),
    );
  }

  /// Watches a single chat thread doc (used for live peer read-receipt ticks).
  static Stream<ChatThread?> watchThread(String chatId) {
    final ref = _chatsRef();
    if (ref == null || chatId.trim().isEmpty) {
      return Stream.value(null);
    }
    return ref
        .doc(chatId)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) return null;
          return ChatThread.fromMap(doc.id, data);
        })
        .handleError((_) {});
  }

  /// Updates Firestore `lastReadBy.<myUid>` so the sender sees green ticks.
  static Future<void> markChatReadRemote({
    required String chatId,
    required String myUid,
  }) async {
    final ref = _chatsRef();
    if (ref == null || chatId.trim().isEmpty || myUid.trim().isEmpty) return;
    try {
      await ref.doc(chatId).update({
        'lastReadBy.$myUid': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Ignore if thread does not exist yet or rules not published.
    }
  }

  /// Updates Firestore `typingBy.<myUid>` for live WhatsApp-style "typing...".
  static Future<void> setTyping({
    required String chatId,
    required String myUid,
    required bool isTyping,
  }) async {
    final ref = _chatsRef();
    if (ref == null || chatId.trim().isEmpty || myUid.trim().isEmpty) return;
    try {
      await ref.doc(chatId).update({'typingBy.$myUid': isTyping});
    } catch (_) {
      // Ignore if thread does not exist yet or rules not published.
    }
  }

  /// Sends a short voice message (AAC/M4A base64 encoded for free Spark tier).
  static Future<void> sendVoiceMessage({
    required String myUid,
    required String myName,
    String? myPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
    required String audioBase64,
    required int durationSec,
    ChatMessage? replyTo,
    bool isForwarded = false,
  }) async {
    final ref = _chatsRef();
    if (ref == null) {
      throw StateError('Cloud service is not initialized.');
    }
    if (audioBase64.length > 345000) {
      throw StateError('Voice message is too long. Please keep it under 45s.');
    }
    final chatId = ChatThread.chatIdFor(myUid, peerUid);
    final participants = [myUid, peerUid]..sort();
    const preview = 'Voice message';

    final threadDoc = ref.doc(chatId);
    final msgDoc = threadDoc.collection('messages').doc();

    final msgPayload = <String, dynamic>{
      'senderId': myUid,
      'senderName': myName,
      'text': preview,
      'messageType': 'voice',
      'audioBase64': audioBase64,
      'audioDurationSec': durationSec.clamp(0, 120),
      'createdAt': FieldValue.serverTimestamp(),
      if (isForwarded) 'isForwarded': true,
      if (replyTo != null && !replyTo.isDeleted) ...{
        'replyToId': replyTo.id,
        'replyToSender': replyTo.senderName,
        'replyToText': replyTo.text.length > 300
            ? '${replyTo.text.substring(0, 300)}…'
            : replyTo.text,
      },
    };

    final batch = FirebaseFirestore.instance.batch();
    batch.set(threadDoc, {
      'participants': participants,
      'participantNames': {myUid: myName, peerUid: peerName},
      'participantPhotos': {myUid: myPhoto ?? '', peerUid: peerPhoto ?? ''},
      'lastMessage': '🎤 $preview',
      'lastSenderId': myUid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(msgDoc, msgPayload);
    await batch.commit();
    unawaited(
      PushNotificationService.dispatchPush({
        'type': 'chat_message',
        'targetUid': peerUid,
        'chatId': chatId,
        'senderName': myName,
        'preview': '🎤 Voice message',
      }),
    );
  }

  /// Sends a compressed JPEG image (base64 encoded for free Spark tier).
  static Future<void> sendImageMessage({
    required String myUid,
    required String myName,
    String? myPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
    required String mediaBase64,
    required String fileName,
    required int fileSize,
    String mimeType = 'image/jpeg',
    String caption = '',
    ChatMessage? replyTo,
    bool isForwarded = false,
  }) async {
    final ref = _chatsRef();
    if (ref == null) {
      throw StateError('Cloud service is not initialized.');
    }
    if (mediaBase64.length > 690000) {
      throw StateError(
        'Image is too large for free tier. Please pick a smaller photo.',
      );
    }
    final chatId = ChatThread.chatIdFor(myUid, peerUid);
    final participants = [myUid, peerUid]..sort();
    final preview = caption.trim().isNotEmpty ? caption.trim() : 'Photo';

    final threadDoc = ref.doc(chatId);
    final msgDoc = threadDoc.collection('messages').doc();

    final msgPayload = <String, dynamic>{
      'senderId': myUid,
      'senderName': myName,
      'text': preview,
      'messageType': 'image',
      'mediaBase64': mediaBase64,
      'fileName': fileName.length > 200 ? fileName.substring(0, 200) : fileName,
      'fileSize': fileSize,
      'mimeType': mimeType,
      'createdAt': FieldValue.serverTimestamp(),
      if (isForwarded) 'isForwarded': true,
      if (replyTo != null && !replyTo.isDeleted) ...{
        'replyToId': replyTo.id,
        'replyToSender': replyTo.senderName,
        'replyToText': replyTo.text.length > 300
            ? '${replyTo.text.substring(0, 300)}…'
            : replyTo.text,
      },
    };

    final batch = FirebaseFirestore.instance.batch();
    batch.set(threadDoc, {
      'participants': participants,
      'participantNames': {myUid: myName, peerUid: peerName},
      'participantPhotos': {myUid: myPhoto ?? '', peerUid: peerPhoto ?? ''},
      'lastMessage': '📷 $preview',
      'lastSenderId': myUid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(msgDoc, msgPayload);
    await batch.commit();
    unawaited(
      PushNotificationService.dispatchPush({
        'type': 'chat_message',
        'targetUid': peerUid,
        'chatId': chatId,
        'senderName': myName,
        'preview': '📷 $preview',
      }),
    );
  }

  /// Sends a small document/file (base64 encoded for free Spark tier).
  static Future<void> sendFileMessage({
    required String myUid,
    required String myName,
    String? myPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
    required String mediaBase64,
    required String fileName,
    required int fileSize,
    String mimeType = 'application/octet-stream',
    ChatMessage? replyTo,
    bool isForwarded = false,
  }) async {
    final ref = _chatsRef();
    if (ref == null) {
      throw StateError('Cloud service is not initialized.');
    }
    if (mediaBase64.length > 690000) {
      throw StateError(
        'File is too large (max ~500 KB on free tier). Please compress it.',
      );
    }
    final chatId = ChatThread.chatIdFor(myUid, peerUid);
    final participants = [myUid, peerUid]..sort();
    final safeName = fileName.length > 200
        ? fileName.substring(0, 200)
        : fileName;

    final threadDoc = ref.doc(chatId);
    final msgDoc = threadDoc.collection('messages').doc();

    final msgPayload = <String, dynamic>{
      'senderId': myUid,
      'senderName': myName,
      'text': safeName,
      'messageType': 'file',
      'mediaBase64': mediaBase64,
      'fileName': safeName,
      'fileSize': fileSize,
      'mimeType': mimeType,
      'createdAt': FieldValue.serverTimestamp(),
      if (isForwarded) 'isForwarded': true,
      if (replyTo != null && !replyTo.isDeleted) ...{
        'replyToId': replyTo.id,
        'replyToSender': replyTo.senderName,
        'replyToText': replyTo.text.length > 300
            ? '${replyTo.text.substring(0, 300)}…'
            : replyTo.text,
      },
    };

    final batch = FirebaseFirestore.instance.batch();
    batch.set(threadDoc, {
      'participants': participants,
      'participantNames': {myUid: myName, peerUid: peerName},
      'participantPhotos': {myUid: myPhoto ?? '', peerUid: peerPhoto ?? ''},
      'lastMessage': '📄 $safeName',
      'lastSenderId': myUid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(msgDoc, msgPayload);
    await batch.commit();
    unawaited(
      PushNotificationService.dispatchPush({
        'type': 'chat_message',
        'targetUid': peerUid,
        'chatId': chatId,
        'senderName': myName,
        'preview': '📄 $safeName',
      }),
    );
  }

  /// Soft-deletes a message for both participants ("Delete for everyone").
  static Future<void> deleteMessageForEveryone({
    required String chatId,
    required String messageId,
  }) async {
    final ref = _chatsRef();
    if (ref == null || chatId.isEmpty || messageId.isEmpty) return;
    await ref.doc(chatId).collection('messages').doc(messageId).update({
      'text': '',
      'isDeleted': true,
      'replyToId': null,
      'replyToSender': null,
      'replyToText': null,
      'audioBase64': null,
      'audioDurationSec': null,
      'mediaBase64': null,
      'fileName': null,
      'fileSize': null,
      'mimeType': null,
    });
  }
}
