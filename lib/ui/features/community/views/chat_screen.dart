import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'package:employeer_app/data/services/chat_service.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/domain/models/chat_message.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/time_format_helper.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/features/community/view_models/call_controller.dart';
import 'package:employeer_app/ui/features/community/views/call_screen.dart';
import 'package:employeer_app/ui/features/community/views/colleague_info_screen.dart';
import 'package:employeer_app/ui/features/community/widgets/voice_message_bubble.dart';

/// Authentic WhatsApp-style 1-to-1 app-to-app chat screen powered by
/// Cloud Firestore real-time snapshots.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.myProfile,
    required this.peer,
    required this.languageController,
    this.recentCalls = const [],
    this.messagesStream,
    this.onSendMessage,
  });

  final EmployeeProfile myProfile;
  final CommunityProfile peer;
  final LanguageController languageController;
  final List<CallSession> recentCalls;
  final Stream<List<ChatMessage>>? messagesStream;
  final Future<void> Function(String text)? onSendMessage;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color _waEmerald = Color(0xFF00A884);
  static const Color _waChatBgLight = Color(0xFFEFEAE2);
  static const Color _waChatBgDark = Color(0xFF0B141A);
  static const Color _waOutLight = Color(0xFFD9FDD3);
  static const Color _waOutDark = Color(0xFF005C4B);
  static const Color _waInDark = Color(0xFF202C33);

  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final AudioRecorder _recorder = AudioRecorder();
  late final String _chatId;
  Stream<List<ChatMessage>>? _stream;
  StreamSubscription<ChatThread?>? _threadSub;
  DateTime? _peerLastReadAt;
  bool _peerTyping = false;
  bool _localTyping = false;
  Timer? _typingTimer;
  List<ChatMessage> _cachedMessages = const [];
  Set<String> _hiddenIds = {};
  Set<String> _starredIds = {};
  Map<String, String> _reactions = {};
  Set<String> _selectedIds = {};
  List<ChatMessage> _visibleMessages = const [];
  final Map<String, GlobalKey> _messageKeys = {};
  String? _highlightedMessageId;
  Timer? _highlightTimer;
  static const List<String> _quickReactions = [
    '👍',
    '❤️',
    '😂',
    '😮',
    '😢',
    '🙏',
  ];
  ChatMessage? _replyTo;
  bool _sending = false;
  bool _initializing = true;
  bool _threadCreated = false;
  bool _showEmojiPicker = false;
  bool _hasText = false;
  bool _chatMuted = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  String? _recordPath;
  int _emojiTab = 0;

  static const List<List<String>> _emojiGroups = [
    [
      '😀',
      '😁',
      '😂',
      '🤣',
      '😊',
      '😍',
      '🥰',
      '😘',
      '😅',
      '😉',
      '😎',
      '😇',
      '🙂',
      '🤔',
      '🤗',
      '😐',
      '😔',
      '😢',
      '😭',
      '😡',
      '😱',
      '😴',
      '🤒',
      '🥳',
    ],
    [
      '👋',
      '🙏',
      '🤝',
      '👍',
      '👎',
      '👏',
      '💪',
      '👌',
      '✌️',
      '🤞',
      '🙌',
      '🫶',
      '❤️',
      '🧡',
      '💚',
      '💙',
      '💜',
      '🖤',
      '💔',
      '✨',
      '🔥',
      '💯',
      '🎉',
      '⭐',
    ],
    [
      '✅',
      '❌',
      '⚠️',
      'ℹ️',
      '📅',
      '⏰',
      '📞',
      '📧',
      '💼',
      '📄',
      '📎',
      '📌',
      '📍',
      '🏢',
      '💰',
      '🧾',
      '☕',
      '🍽️',
      '🚗',
      '🌧️',
      '☀️',
      '🌙',
      '🕌',
      '🤲',
    ],
  ];

  @override
  void initState() {
    super.initState();
    _textCtrl.addListener(() {
      final nonEmpty = _textCtrl.text.trim().isNotEmpty;
      if (nonEmpty != _hasText && mounted) {
        setState(() => _hasText = nonEmpty);
      }
      _onTypingChanged(nonEmpty);
    });
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _showEmojiPicker && mounted) {
        setState(() => _showEmojiPicker = false);
      }
    });
    _chatId = ChatThread.chatIdFor(widget.myProfile.id, widget.peer.uid);
    if (widget.messagesStream != null) {
      _stream = widget.messagesStream;
      _initializing = false;
      _threadCreated = true;
    } else {
      _bootstrapChat();
    }
  }

  Future<void> _bootstrapChat() async {
    final results = await Future.wait([
      ChatService.loadCachedMessages(_chatId),
      ChatService.loadHiddenMessageIds(_chatId),
      ChatService.loadStarredMessageIds(_chatId),
      ChatService.loadReactions(_chatId),
    ]);
    final cached = results[0] as List<ChatMessage>;
    final hidden = results[1] as Set<String>;
    final starred = results[2] as Set<String>;
    final reactions = results[3] as Map<String, String>;
    if (mounted) {
      setState(() {
        _hiddenIds = hidden;
        _starredIds = starred;
        _reactions = reactions;
        if (cached.isNotEmpty) {
          _cachedMessages = cached;
        }
      });
      if (cached.isNotEmpty) _scrollToBottom();
    }
    await ChatService.markChatRead(_chatId);
    final exists = await ChatService.threadExists(_chatId);
    if (!mounted) return;
    setState(() {
      _threadCreated = exists;
      _initializing = false;
      if (exists) {
        _stream = ChatService.watchMessages(_chatId);
        ChatService.markChatReadRemote(
          chatId: _chatId,
          myUid: widget.myProfile.id,
        );
        _subscribeThread();
      }
    });
  }

  void _subscribeThread() {
    _threadSub?.cancel();
    _threadSub = ChatService.watchThread(_chatId).listen((thread) {
      if (!mounted || thread == null) return;
      final peerRead = thread.lastReadBy[widget.peer.uid];
      final peerTyping = thread.typingBy[widget.peer.uid] == true;
      if (peerRead != _peerLastReadAt || peerTyping != _peerTyping) {
        setState(() {
          _peerLastReadAt = peerRead;
          _peerTyping = peerTyping;
        });
      }
    });
  }

  void _onTypingChanged(bool hasContent) {
    if (widget.messagesStream != null || !_threadCreated) return;
    _typingTimer?.cancel();
    if (!hasContent) {
      if (_localTyping) {
        _localTyping = false;
        ChatService.setTyping(
          chatId: _chatId,
          myUid: widget.myProfile.id,
          isTyping: false,
        );
      }
      return;
    }
    if (!_localTyping) {
      _localTyping = true;
      ChatService.setTyping(
        chatId: _chatId,
        myUid: widget.myProfile.id,
        isTyping: true,
      );
    }
    _typingTimer = Timer(const Duration(milliseconds: 2500), () {
      if (_localTyping) {
        _localTyping = false;
        ChatService.setTyping(
          chatId: _chatId,
          myUid: widget.myProfile.id,
          isTyping: false,
        );
      }
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    if (_localTyping && widget.messagesStream == null && _threadCreated) {
      _localTyping = false;
      ChatService.setTyping(
        chatId: _chatId,
        myUid: widget.myProfile.id,
        isTyping: false,
      );
    }
    _threadSub?.cancel();
    _highlightTimer?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
    _focusNode.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _formatRecordDuration(int sec) {
    final m = (sec ~/ 60).toString();
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _startVoiceRecording() async {
    if (_isRecording || _sending) return;
    final perm = await Permission.microphone.request();
    if (!perm.isGranted) {
      if (mounted) {
        _showFeatureNotice(
          'Microphone permission is required for voice messages.',
          'ভয়েস মেসেজের জন্য মাইক্রোফোন পারমিশন দিন।',
        );
      }
      return;
    }

    try {
      final tempDir = await getTemporaryDirectory();
      final path =
          '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 24000,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted) return;
      _recordPath = path;
      _recordSeconds = 0;
      setState(() {
        _isRecording = true;
        _showEmojiPicker = false;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_isRecording) return;
        setState(() => _recordSeconds++);
        if (_recordSeconds >= 45) {
          _stopAndSendVoiceRecording();
        }
      });
    } catch (e) {
      if (mounted) {
        _showFeatureNotice(
          'Could not start recording: $e',
          'রেকর্ডিং শুরু করা যায়নি: $e',
        );
      }
    }
  }

  Future<void> _cancelVoiceRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    final p = _recordPath;
    _recordPath = null;
    if (p != null) {
      try {
        final f = File(p);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopAndSendVoiceRecording() async {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    final duration = _recordSeconds.clamp(1, 120);
    final replySnapshot = _replyTo;
    setState(() {
      _isRecording = false;
      _sending = true;
      _replyTo = null;
    });

    try {
      final path = await _recorder.stop() ?? _recordPath;
      _recordPath = null;
      if (path == null) {
        throw StateError('No audio file recorded.');
      }
      final file = File(path);
      final bytes = await file.readAsBytes();
      final audioBase64 = base64Encode(bytes);

      final optimistic = ChatMessage(
        id: 'local_voice_${DateTime.now().microsecondsSinceEpoch}',
        senderId: widget.myProfile.id,
        senderName: widget.myProfile.fullName,
        text: 'Voice message',
        messageType: 'voice',
        audioBase64: audioBase64,
        audioDurationSec: duration,
        createdAt: DateTime.now(),
        replyToId: replySnapshot?.id,
        replyToSender: replySnapshot?.senderName,
        replyToText: replySnapshot?.text,
      );
      if (mounted) {
        setState(() => _cachedMessages = [..._cachedMessages, optimistic]);
        _scrollToBottom();
      }

      await ChatService.sendVoiceMessage(
        myUid: widget.myProfile.id,
        myName: widget.myProfile.fullName,
        myPhoto: widget.myProfile.photoBase64,
        peerUid: widget.peer.uid,
        peerName: widget.peer.fullName,
        peerPhoto: widget.peer.photoBase64,
        audioBase64: audioBase64,
        durationSec: duration,
        replyTo: replySnapshot,
      );
      if (!_threadCreated && mounted) {
        setState(() {
          _threadCreated = true;
          _stream = ChatService.watchMessages(_chatId);
        });
      }
    } catch (e) {
      if (mounted) {
        _showFeatureNotice(
          'Could not send voice message: $e',
          'ভয়েস মেসেজ পাঠানো যায়নি: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _recordSeconds = 0;
        });
      }
    }
  }

  void _toggleEmojiPicker() {
    if (_showEmojiPicker) {
      setState(() => _showEmojiPicker = false);
      _focusNode.requestFocus();
    } else {
      _focusNode.unfocus();
      setState(() => _showEmojiPicker = true);
    }
  }

  void _insertEmoji(String emoji) {
    final text = _textCtrl.text;
    final sel = _textCtrl.selection;
    final start = sel.start >= 0 ? sel.start : text.length;
    final end = sel.end >= 0 ? sel.end : text.length;
    final updated = text.replaceRange(start, end, emoji);
    _textCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  void _backspaceText() {
    final text = _textCtrl.text;
    if (text.isEmpty) return;
    final chars = text.characters;
    final updated = chars.take(chars.length - 1).toString();
    _textCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
  }

  void _showFeatureNotice(String en, String bn) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(widget.languageController.tr(en, bn)),
        ),
      );
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    if (_sending) return;
    try {
      if (source == ImageSource.camera) {
        final perm = await Permission.camera.request();
        if (!perm.isGranted) {
          _showFeatureNotice(
            'Camera permission is required to take photos.',
            'ছবি তোলার জন্য ক্যামেরা পারমিশন প্রয়োজন।',
          );
          return;
        }
      }
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 960,
        maxHeight: 960,
        imageQuality: 68,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 500000) {
        _showFeatureNotice(
          'Photo is too large (max ~500 KB on free tier). Please try a smaller photo.',
          'ছবিটি অনেক বড় (ফ্রি টিয়ারে সর্বোচ্চ ~৫০০ KB)। ছোট ছবি নির্বাচন করুন।',
        );
        return;
      }
      setState(() => _sending = true);
      final encoded = base64Encode(bytes);
      final reply = _replyTo;
      await ChatService.sendImageMessage(
        myUid: widget.myProfile.id,
        myName: widget.myProfile.fullName,
        myPhoto: widget.myProfile.photoBase64,
        peerUid: widget.peer.uid,
        peerName: widget.peer.fullName,
        peerPhoto: widget.peer.photoBase64,
        mediaBase64: encoded,
        fileName: picked.name.isNotEmpty ? picked.name : 'photo.jpg',
        fileSize: bytes.length,
        replyTo: reply,
      );
      if (!mounted) return;
      setState(() {
        _replyTo = null;
        _sending = false;
        if (!_threadCreated) {
          _threadCreated = true;
          _stream = ChatService.watchMessages(_chatId);
          _subscribeThread();
        }
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showFeatureNotice(
        'Could not send photo: $e',
        'ছবি পাঠানো যায়নি। আবার চেষ্টা করুন।',
      );
    }
  }

  Future<void> _pickAndSendDocument() async {
    if (_sending) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'txt',
          'csv',
          'png',
          'jpg',
          'jpeg',
        ],
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final file = result.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null || bytes.isEmpty) return;
      if (bytes.length > 500000) {
        _showFeatureNotice(
          'File is too large (max ~500 KB on free tier). Please compress it first.',
          'ফাইলটি অনেক বড় (ফ্রি টিয়ারে সর্বোচ্চ ~৫০০ KB)। ছোট করে পাঠান।',
        );
        return;
      }
      final ext = (file.extension ?? '').toLowerCase();
      final isImageExt = ext == 'jpg' || ext == 'jpeg' || ext == 'png';
      final mime = switch (ext) {
        'pdf' => 'application/pdf',
        'doc' => 'application/msword',
        'docx' =>
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'xls' => 'application/vnd.ms-excel',
        'xlsx' =>
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'txt' => 'text/plain',
        'csv' => 'text/csv',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        _ => 'application/octet-stream',
      };
      setState(() => _sending = true);
      final encoded = base64Encode(bytes);
      final reply = _replyTo;
      if (isImageExt) {
        await ChatService.sendImageMessage(
          myUid: widget.myProfile.id,
          myName: widget.myProfile.fullName,
          myPhoto: widget.myProfile.photoBase64,
          peerUid: widget.peer.uid,
          peerName: widget.peer.fullName,
          peerPhoto: widget.peer.photoBase64,
          mediaBase64: encoded,
          fileName: file.name,
          fileSize: bytes.length,
          mimeType: mime,
          replyTo: reply,
        );
      } else {
        await ChatService.sendFileMessage(
          myUid: widget.myProfile.id,
          myName: widget.myProfile.fullName,
          myPhoto: widget.myProfile.photoBase64,
          peerUid: widget.peer.uid,
          peerName: widget.peer.fullName,
          peerPhoto: widget.peer.photoBase64,
          mediaBase64: encoded,
          fileName: file.name,
          fileSize: bytes.length,
          mimeType: mime,
          replyTo: reply,
        );
      }
      if (!mounted) return;
      setState(() {
        _replyTo = null;
        _sending = false;
        if (!_threadCreated) {
          _threadCreated = true;
          _stream = ChatService.watchMessages(_chatId);
          _subscribeThread();
        }
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showFeatureNotice(
        'Could not send file: $e',
        'ফাইল পাঠানো যায়নি। আবার চেষ্টা করুন।',
      );
    }
  }

  void _openImageViewer(ChatMessage m) {
    final b64 = m.mediaBase64;
    if (b64 == null || b64.isEmpty) return;
    final bytes = base64Decode(b64);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              m.fileName ?? m.senderName,
              style: const TextStyle(fontSize: 15),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              maxScale: 4,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveDocumentToDevice(ChatMessage m) async {
    final b64 = m.mediaBase64;
    if (b64 == null || b64.isEmpty) return;
    try {
      final bytes = base64Decode(b64);
      final dir = await getApplicationDocumentsDirectory();
      final safeName = (m.fileName ?? 'document_${m.id}').replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final outFile = File('${dir.path}/$safeName');
      await outFile.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.languageController.tr(
              'Saved: $safeName',
              'সংরক্ষিত হয়েছে: $safeName',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      _showFeatureNotice(
        'Could not save document on this device.',
        'ফাইলটি সংরক্ষণ করা যায়নি।',
      );
    }
  }

  void _openAttachmentSheet() {
    final lang = widget.languageController;
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.tr('Share Attachment', 'ফাইল বা মিডিয়া শেয়ার করুন'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 1.08,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _AttachOption(
                  icon: Icons.description_rounded,
                  label: lang.tr('Document', 'ডকুমেন্ট'),
                  color: const Color(0xFF5F66CD),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendDocument();
                  },
                ),
                _AttachOption(
                  icon: Icons.camera_alt_rounded,
                  label: lang.tr('Camera', 'ক্যামেরা'),
                  color: const Color(0xFFD3396D),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendImage(ImageSource.camera);
                  },
                ),
                _AttachOption(
                  icon: Icons.photo_library_rounded,
                  label: lang.tr('Gallery', 'গ্যালারি'),
                  color: const Color(0xFFAC44CF),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndSendImage(ImageSource.gallery);
                  },
                ),
                _AttachOption(
                  icon: Icons.headphones_rounded,
                  label: lang.tr('Audio', 'অডিও'),
                  color: const Color(0xFFEE7B22),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showFeatureNotice(
                      'Audio sharing will be connected next.',
                      'অডিও শেয়ারিং শীঘ্রই যুক্ত হবে।',
                    );
                  },
                ),
                _AttachOption(
                  icon: Icons.location_on_rounded,
                  label: lang.tr('Location', 'লোকেশন'),
                  color: _waEmerald,
                  onTap: () {
                    Navigator.pop(ctx);
                    final loc = [
                      widget.myProfile.upazila,
                      widget.myProfile.district,
                    ].where((s) => s.trim().isNotEmpty).join(', ');
                    if (loc.isNotEmpty) {
                      _textCtrl.text = '📍 $loc';
                    } else {
                      _showFeatureNotice(
                        'Add your location in Profile Setup first.',
                        'প্রোফাইল সেটআপে আপনার জেলা ও উপজেলা যোগ করুন।',
                      );
                    }
                  },
                ),
                _AttachOption(
                  icon: Icons.person_rounded,
                  label: lang.tr('Contact', 'কন্টাক্ট'),
                  color: const Color(0xFF009DE2),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openInfo();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _startCall({required bool isVideo}) {
    final controller = CallController(
      myUid: widget.myProfile.id,
      myName: widget.myProfile.fullName,
      myPhoto: widget.myProfile.photoBase64,
      peerUid: widget.peer.uid,
      peerName: widget.peer.fullName,
      peerPhoto: widget.peer.photoBase64,
      isVideo: isVideo,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => CallScreen(
          controller: controller,
          languageController: widget.languageController,
        ),
      ),
    );
  }

  void _openInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColleagueInfoScreen(
          myProfile: widget.myProfile,
          peer: widget.peer,
          languageController: widget.languageController,
          recentCalls: widget.recentCalls,
        ),
      ),
    );
  }

  Future<void> _openForwardPicker(ChatMessage m) async {
    final lang = widget.languageController;
    final tokens = context.tokens;
    var peers = await CommunityService.loadCachedProfiles();
    if (peers.isEmpty) {
      peers = await CommunityService.fetchProfiles();
    }
    final others = peers.where((p) => p.uid != widget.myProfile.id).toList();
    if (!mounted) return;
    if (others.isEmpty) {
      _showFeatureNotice(
        'No colleagues available to forward to.',
        'ফরওয়ার্ড করার জন্য কোনো সহকর্মী পাওয়া যায়নি।',
      );
      return;
    }

    final target = await showModalBottomSheet<CommunityProfile>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Text(
              lang.tr('Forward to...', 'ফরওয়ার্ড করুন...'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: others.length,
              itemBuilder: (_, i) {
                final p = others[i];
                return ListTile(
                  leading: ProfileAvatar(
                    fullName: p.fullName,
                    photoBase64: p.photoBase64,
                    radius: 20,
                    backgroundColor: _waEmerald.withValues(alpha: 0.14),
                    foregroundColor: _waEmerald,
                  ),
                  title: Text(
                    p.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: p.designation.isNotEmpty
                      ? Text(
                          p.designation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, p),
                );
              },
            ),
          ),
        ],
      ),
    );

    if (target == null || !mounted) return;
    try {
      if (m.isVoice) {
        await ChatService.sendVoiceMessage(
          myUid: widget.myProfile.id,
          myName: widget.myProfile.fullName,
          myPhoto: widget.myProfile.photoBase64,
          peerUid: target.uid,
          peerName: target.fullName,
          peerPhoto: target.photoBase64,
          audioBase64: m.audioBase64!,
          durationSec: m.audioDurationSec ?? 1,
          isForwarded: true,
        );
      } else {
        await ChatService.sendMessage(
          myUid: widget.myProfile.id,
          myName: widget.myProfile.fullName,
          myPhoto: widget.myProfile.photoBase64,
          peerUid: target.uid,
          peerName: target.fullName,
          peerPhoto: target.photoBase64,
          text: m.text,
          isForwarded: true,
        );
      }
      if (mounted) {
        _showFeatureNotice(
          'Forwarded to ${target.fullName}.',
          '${target.fullName}-কে ফরওয়ার্ড করা হয়েছে।',
        );
      }
    } catch (e) {
      if (mounted) {
        _showFeatureNotice(
          'Could not forward message: $e',
          'মেসেজ ফরওয়ার্ড করা যায়নি: $e',
        );
      }
    }
  }

  void _toggleSelection(ChatMessage m) {
    setState(() {
      if (_selectedIds.contains(m.id)) {
        _selectedIds = {..._selectedIds}..remove(m.id);
      } else {
        _selectedIds = {..._selectedIds, m.id};
      }
    });
  }

  void _clearSelection() {
    if (_selectedIds.isEmpty) return;
    setState(() => _selectedIds = {});
  }

  List<ChatMessage> get _selectedMessages =>
      _visibleMessages.where((m) => _selectedIds.contains(m.id)).toList();

  Future<void> _toggleReaction(String messageId, String emoji) async {
    final next = Map<String, String>.from(_reactions);
    if (next[messageId] == emoji) {
      next.remove(messageId);
    } else {
      next[messageId] = emoji;
    }
    setState(() {
      _reactions = next;
      _selectedIds = {};
    });
    await ChatService.saveReactions(_chatId, next);
  }

  Future<void> _toggleStarSelected() async {
    final selected = _selectedIds;
    if (selected.isEmpty) return;
    final allStarred = selected.every(_starredIds.contains);
    final next = {..._starredIds};
    if (allStarred) {
      next.removeAll(selected);
    } else {
      next.addAll(selected);
    }
    setState(() {
      _starredIds = next;
      _selectedIds = {};
    });
    await ChatService.saveStarredMessageIds(_chatId, next);
  }

  Future<void> _deleteSelectedMessages() async {
    final selected = _selectedMessages;
    if (selected.isEmpty) return;
    final lang = widget.languageController;
    final tokens = context.tokens;
    final canDeleteForEveryone = selected.every(
      (m) =>
          m.senderId == widget.myProfile.id &&
          !m.isDeleted &&
          !m.id.startsWith('local_'),
    );

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          lang.tr(
            'Delete ${selected.length} message${selected.length > 1 ? 's' : ''}?',
            '${selected.length}টি মেসেজ মুছবেন?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(lang.tr('Cancel', 'বাতিল')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'me'),
            child: Text(
              lang.tr('Delete for me', 'আমার কাছ থেকে মুছুন'),
              style: TextStyle(color: tokens.error),
            ),
          ),
          if (canDeleteForEveryone)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: tokens.error),
              onPressed: () => Navigator.pop(ctx, 'everyone'),
              child: Text(
                lang.tr('Delete for everyone', 'সবার কাছ থেকে মুছুন'),
              ),
            ),
        ],
      ),
    );

    if (choice == null || !mounted) return;
    if (choice == 'me') {
      final newHidden = {..._hiddenIds};
      for (final m in selected) {
        newHidden.add(m.id);
        await ChatService.hideMessageLocally(_chatId, m.id);
      }
      if (mounted) {
        setState(() {
          _hiddenIds = newHidden;
          _selectedIds = {};
        });
      }
    } else if (choice == 'everyone') {
      setState(() => _selectedIds = {});
      for (final m in selected) {
        try {
          await ChatService.deleteMessageForEveryone(
            chatId: _chatId,
            messageId: m.id,
          );
        } catch (e) {
          if (mounted) {
            _showFeatureNotice(
              'Could not delete for everyone: $e',
              'সবার কাছ থেকে মোছা যায়নি: $e',
            );
          }
        }
      }
    }
  }

  Future<void> _forwardSelectedMessages() async {
    final selected = _selectedMessages.where((m) => !m.isDeleted).toList();
    if (selected.isEmpty) return;
    if (selected.length == 1) {
      _clearSelection();
      await _openForwardPicker(selected.first);
      return;
    }
    final lang = widget.languageController;
    final tokens = context.tokens;
    var peers = await CommunityService.loadCachedProfiles();
    if (peers.isEmpty) {
      peers = await CommunityService.fetchProfiles();
    }
    final others = peers.where((p) => p.uid != widget.myProfile.id).toList();
    if (!mounted) return;
    if (others.isEmpty) {
      _showFeatureNotice(
        'No colleagues available to forward to.',
        'ফরওয়ার্ড করার জন্য কোনো সহকর্মী পাওয়া যায়নি।',
      );
      return;
    }
    final target = await showModalBottomSheet<CommunityProfile>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Text(
              lang.tr(
                'Forward ${selected.length} messages to...',
                '${selected.length}টি মেসেজ ফরওয়ার্ড করুন...',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: others.length,
              itemBuilder: (_, i) {
                final p = others[i];
                return ListTile(
                  leading: ProfileAvatar(
                    fullName: p.fullName,
                    photoBase64: p.photoBase64,
                    radius: 20,
                    backgroundColor: _waEmerald.withValues(alpha: 0.14),
                    foregroundColor: _waEmerald,
                  ),
                  title: Text(p.fullName, maxLines: 1),
                  onTap: () => Navigator.pop(ctx, p),
                );
              },
            ),
          ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    _clearSelection();
    for (final m in selected) {
      try {
        if (m.isVoice) {
          await ChatService.sendVoiceMessage(
            myUid: widget.myProfile.id,
            myName: widget.myProfile.fullName,
            myPhoto: widget.myProfile.photoBase64,
            peerUid: target.uid,
            peerName: target.fullName,
            peerPhoto: target.photoBase64,
            audioBase64: m.audioBase64!,
            durationSec: m.audioDurationSec ?? 1,
            isForwarded: true,
          );
        } else {
          await ChatService.sendMessage(
            myUid: widget.myProfile.id,
            myName: widget.myProfile.fullName,
            myPhoto: widget.myProfile.photoBase64,
            peerUid: target.uid,
            peerName: target.fullName,
            peerPhoto: target.photoBase64,
            text: m.text,
            isForwarded: true,
          );
        }
      } catch (_) {}
    }
    if (mounted) {
      _showFeatureNotice(
        'Forwarded ${selected.length} messages to ${target.fullName}.',
        '${target.fullName}-কে ${selected.length}টি মেসেজ ফরওয়ার্ড করা হয়েছে।',
      );
    }
  }

  void _jumpToMessage(String? targetId) {
    if (targetId == null || targetId.isEmpty) return;
    final key = _messageKeys[targetId];
    final targetCtx = key?.currentContext;
    if (targetCtx == null) {
      _showFeatureNotice(
        'Original message is not in the visible list.',
        'মূল মেসেজটি এই মুহূর্তে তালিকায় পাওয়া যায়নি।',
      );
      return;
    }
    Scrollable.ensureVisible(
      targetCtx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      alignment: 0.4,
    );
    _highlightTimer?.cancel();
    setState(() => _highlightedMessageId = targetId);
    _highlightTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _highlightedMessageId = null);
    });
  }

  void _openMessageActions(ChatMessage m, bool isMine) {
    final lang = widget.languageController;
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            8,
            0,
            8,
            16 + MediaQuery.of(ctx).viewPadding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!m.isDeleted) ...[
                ListTile(
                  leading: const Icon(Icons.reply_rounded, color: _waEmerald),
                  title: Text(lang.tr('Reply', 'রিপ্লাই')),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _replyTo = m);
                    _focusNode.requestFocus();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.forward_rounded, color: _waEmerald),
                  title: Text(lang.tr('Forward', 'ফরওয়ার্ড')),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openForwardPicker(m);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: Text(lang.tr('Share', 'শেয়ার')),
                  onTap: () {
                    Navigator.pop(ctx);
                    Clipboard.setData(ClipboardData(text: m.text));
                    _showFeatureNotice(
                      'Message copied to share.',
                      'শেয়ার করার জন্য মেসেজ কপি করা হয়েছে।',
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text(lang.tr('Copy', 'কপি')),
                  onTap: () {
                    Navigator.pop(ctx);
                    Clipboard.setData(ClipboardData(text: m.text));
                    _showFeatureNotice(
                      'Message copied.',
                      'মেসেজ কপি করা হয়েছে।',
                    );
                  },
                ),
              ],
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: tokens.error,
                ),
                title: Text(
                  lang.tr('Delete for me', 'আমার কাছ থেকে মুছুন'),
                  style: TextStyle(color: tokens.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ChatService.hideMessageLocally(_chatId, m.id);
                  if (mounted) {
                    setState(() => _hiddenIds = {..._hiddenIds, m.id});
                  }
                },
              ),
              if (isMine && !m.isDeleted && !m.id.startsWith('local_'))
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_rounded,
                    color: tokens.error,
                  ),
                  title: Text(
                    lang.tr('Delete for everyone', 'সবার কাছ থেকে মুছুন'),
                    style: TextStyle(
                      color: tokens.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      await ChatService.deleteMessageForEveryone(
                        chatId: _chatId,
                        messageId: m.id,
                      );
                    } catch (e) {
                      if (mounted) {
                        _showFeatureNotice(
                          'Could not delete for everyone: $e',
                          'সবার কাছ থেকে মোছা যায়নি: $e',
                        );
                      }
                    }
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    final replySnapshot = _replyTo;
    setState(() {
      _sending = true;
      _replyTo = null;
    });
    _textCtrl.clear();

    try {
      if (widget.onSendMessage != null) {
        await widget.onSendMessage!(text);
      } else {
        final optimistic = ChatMessage(
          id: 'local_${DateTime.now().microsecondsSinceEpoch}',
          senderId: widget.myProfile.id,
          senderName: widget.myProfile.fullName,
          text: text,
          createdAt: DateTime.now(),
          replyToId: replySnapshot?.id,
          replyToSender: replySnapshot?.senderName,
          replyToText: replySnapshot?.text,
        );
        setState(() {
          _cachedMessages = [..._cachedMessages, optimistic];
        });
        await ChatService.sendMessage(
          myUid: widget.myProfile.id,
          myName: widget.myProfile.fullName,
          myPhoto: widget.myProfile.photoBase64,
          peerUid: widget.peer.uid,
          peerName: widget.peer.fullName,
          peerPhoto: widget.peer.photoBase64,
          text: text,
          replyTo: replySnapshot,
        );
        if (!_threadCreated && mounted) {
          setState(() {
            _threadCreated = true;
            _stream = ChatService.watchMessages(_chatId);
          });
        }
      }
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        _textCtrl.text = text;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: context.tokens.error,
              content: Text(
                widget.languageController.tr(
                  'Could not send message: $e',
                  'মেসেজ পাঠানো যায়নি: $e',
                ),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? _waChatBgDark : _waChatBgLight;
    final peer = widget.peer;

    final isSelecting = _selectedIds.isNotEmpty;
    final selectedList = _selectedMessages;
    final singleSelected = selectedList.length == 1 ? selectedList.first : null;
    final anyNonDeleted = selectedList.any((m) => !m.isDeleted);
    final allStarred =
        _selectedIds.isNotEmpty && _selectedIds.every(_starredIds.contains);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: isSelecting
          ? AppBar(
              backgroundColor: isDark ? const Color(0xFF1F2C34) : _waEmerald,
              foregroundColor: Colors.white,
              elevation: 1,
              leading: IconButton(
                onPressed: _clearSelection,
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: lang.tr('Cancel', 'বাতিল'),
              ),
              title: Text(
                '${_selectedIds.length}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                if (singleSelected != null && !singleSelected.isDeleted)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _replyTo = singleSelected;
                        _selectedIds = {};
                      });
                      _focusNode.requestFocus();
                    },
                    icon: const Icon(Icons.reply_rounded),
                    tooltip: lang.tr('Reply', 'রিপ্লাই'),
                  ),
                IconButton(
                  onPressed: _toggleStarSelected,
                  icon: Icon(
                    allStarred
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                  ),
                  tooltip: allStarred
                      ? lang.tr('Unstar', 'স্টার সরান')
                      : lang.tr('Star', 'স্টার'),
                ),
                IconButton(
                  onPressed: _deleteSelectedMessages,
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: lang.tr('Delete', 'মুছুন'),
                ),
                if (anyNonDeleted)
                  IconButton(
                    onPressed: _forwardSelectedMessages,
                    icon: const Icon(Icons.forward_rounded),
                    tooltip: lang.tr('Forward', 'ফরওয়ার্ড'),
                  ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  tooltip: lang.tr('More options', 'আরও অপশন'),
                  onSelected: (value) {
                    if (value == 'copy') {
                      final txt = selectedList
                          .where((m) => !m.isDeleted)
                          .map((m) => m.text)
                          .join('\n');
                      if (txt.isNotEmpty) {
                        Clipboard.setData(ClipboardData(text: txt));
                        _showFeatureNotice(
                          'Message copied.',
                          'মেসেজ কপি করা হয়েছে।',
                        );
                      }
                      _clearSelection();
                    } else if (value == 'share') {
                      final txt = selectedList
                          .where((m) => !m.isDeleted)
                          .map((m) => m.text)
                          .join('\n');
                      if (txt.isNotEmpty) {
                        Clipboard.setData(ClipboardData(text: txt));
                        _showFeatureNotice(
                          'Message copied to share.',
                          'শেয়ার করার জন্য মেসেজ কপি করা হয়েছে।',
                        );
                      }
                      _clearSelection();
                    } else if (value == 'info' && singleSelected != null) {
                      final isMine =
                          singleSelected.senderId == widget.myProfile.id;
                      _clearSelection();
                      _openMessageActions(singleSelected, isMine);
                    } else if (value == 'select_all') {
                      setState(() {
                        _selectedIds = _visibleMessages
                            .map((m) => m.id)
                            .toSet();
                      });
                    }
                  },
                  itemBuilder: (_) => [
                    if (anyNonDeleted)
                      PopupMenuItem(
                        value: 'copy',
                        child: Text(lang.tr('Copy', 'কপি')),
                      ),
                    if (anyNonDeleted)
                      PopupMenuItem(
                        value: 'share',
                        child: Text(lang.tr('Share', 'শেয়ার')),
                      ),
                    if (singleSelected != null)
                      PopupMenuItem(
                        value: 'info',
                        child: Text(lang.tr('More actions', 'আরও অ্যাকশন')),
                      ),
                    PopupMenuItem(
                      value: 'select_all',
                      child: Text(lang.tr('Select all', 'সব সিলেক্ট করুন')),
                    ),
                  ],
                ),
              ],
            )
          : AppBar(
              backgroundColor: tokens.surface,
              elevation: 0.5,
              titleSpacing: 0,
              title: InkWell(
                onTap: _openInfo,
                child: Row(
                  children: [
                    ProfileAvatar(
                      fullName: peer.fullName,
                      photoBase64: peer.photoBase64,
                      radius: 19,
                      backgroundColor: _waEmerald.withValues(alpha: 0.14),
                      foregroundColor: _waEmerald,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            peer.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          if (_peerTyping)
                            Text(
                              lang.tr('typing...', 'টাইপ করছে...'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _waEmerald,
                              ),
                            )
                          else if (peer.designation.isNotEmpty ||
                              peer.organizationName.isNotEmpty)
                            Text(
                              [
                                peer.designation,
                                peer.organizationName,
                              ].where((s) => s.trim().isNotEmpty).join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  onPressed: () => _startCall(isVideo: true),
                  icon: const Icon(Icons.videocam_rounded, size: 22),
                  tooltip: lang.tr('Video Call', 'ভিডিও কল'),
                ),
                IconButton(
                  onPressed: () => _startCall(isVideo: false),
                  icon: const Icon(Icons.call_rounded, size: 20),
                  tooltip: lang.tr('Voice Call', 'অডিও কল'),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 21),
                  tooltip: lang.tr('More options', 'আরও অপশন'),
                  onSelected: (value) async {
                    switch (value) {
                      case 'info':
                        _openInfo();
                      case 'media':
                        _showFeatureNotice(
                          'Shared media & documents list will appear here once uploads are enabled.',
                          'ফাইল ও মিডিয়া আপলোড চালু হলে এখানে শেয়ার করা ডকুমেন্ট দেখা যাবে।',
                        );
                      case 'mute':
                        setState(() => _chatMuted = !_chatMuted);
                        _showFeatureNotice(
                          _chatMuted
                              ? 'Notifications muted for this chat.'
                              : 'Notifications unmuted for this chat.',
                          _chatMuted
                              ? 'এই চ্যাটের নোটিফিকেশন মিউট করা হয়েছে।'
                              : 'এই চ্যাটের নোটিফিকেশন চালু করা হয়েছে।',
                        );
                      case 'clear_cache':
                        await ChatService.saveCachedMessages(_chatId, const []);
                        if (mounted) {
                          setState(() => _cachedMessages = const []);
                          _showFeatureNotice(
                            'Local chat cache cleared from this phone.',
                            'এই ফোনের লোকাল চ্যাট ক্যাশ পরিষ্কার করা হয়েছে।',
                          );
                        }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'info',
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 19),
                          const SizedBox(width: 10),
                          Text(lang.tr('View contact', 'প্রোফাইল দেখুন')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'media',
                      child: Row(
                        children: [
                          const Icon(Icons.perm_media_outlined, size: 19),
                          const SizedBox(width: 10),
                          Text(lang.tr('Media & docs', 'মিডিয়া ও ডকুমেন্টস')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'mute',
                      child: Row(
                        children: [
                          Icon(
                            _chatMuted
                                ? Icons.notifications_active_outlined
                                : Icons.notifications_off_outlined,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _chatMuted
                                ? lang.tr('Unmute notifications', 'মিউট খুলুন')
                                : lang.tr(
                                    'Mute notifications',
                                    'নোটিফিকেশন মিউট',
                                  ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'clear_cache',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cleaning_services_outlined,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            lang.tr('Clear local cache', 'লোকাল ক্যাশ মুছুন'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
      body: Column(
        children: [
          Expanded(
            child: _initializing && _cachedMessages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<List<ChatMessage>>(
                    stream: _stream ?? Stream.value(_cachedMessages),
                    initialData: _cachedMessages.isEmpty
                        ? null
                        : _cachedMessages,
                    builder: (context, snap) {
                      final rawMessages =
                          (snap.data != null && snap.data!.isNotEmpty)
                          ? snap.data!
                          : _cachedMessages;
                      final messages = rawMessages
                          .where((m) => !_hiddenIds.contains(m.id))
                          .toList();
                      _visibleMessages = messages;
                      if (snap.connectionState == ConnectionState.waiting &&
                          !snap.hasError &&
                          _threadCreated &&
                          messages.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (messages.isEmpty) {
                        return Center(
                          child: Container(
                            margin: const EdgeInsets.all(24),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? _waInDark.withValues(alpha: 0.9)
                                  : Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 14,
                                  color: _waEmerald,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    lang.tr(
                                      'Start an in-app chat with ${peer.fullName}.',
                                      '${peer.fullName}-এর সাথে ইন-অ্যাপ চ্যাট শুরু করুন।',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final m = messages[i];
                          final isMine = m.senderId == widget.myProfile.id;
                          final bubbleColor = isMine
                              ? (isDark ? _waOutDark : _waOutLight)
                              : (isDark ? _waInDark : Colors.white);
                          final timeStr = m.createdAt != null
                              ? TimeFormatHelper.formatTime(m.createdAt!)
                              : '';
                          final isSelected = _selectedIds.contains(m.id);
                          final isStarred = _starredIds.contains(m.id);
                          final reaction = _reactions[m.id];
                          final isHighlighted = _highlightedMessageId == m.id;
                          final rowKey = _messageKeys.putIfAbsent(
                            m.id,
                            () => GlobalKey(),
                          );
                          final showReactionBar =
                              isSelected &&
                              _selectedIds.length == 1 &&
                              !m.isDeleted;

                          return Container(
                            key: rowKey,
                            color: isSelected
                                ? _waEmerald.withValues(alpha: 0.18)
                                : (isHighlighted
                                      ? _waEmerald.withValues(alpha: 0.28)
                                      : Colors.transparent),
                            padding: const EdgeInsets.symmetric(vertical: 1),
                            child: Align(
                              alignment: isMine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: isMine
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (showReactionBar)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF1F2C34)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.12,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: _quickReactions
                                            .map(
                                              (emoji) => InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                onTap: () => _toggleReaction(
                                                  m.id,
                                                  emoji,
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: reaction == emoji
                                                        ? _waEmerald.withValues(
                                                            alpha: 0.20,
                                                          )
                                                        : Colors.transparent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Text(
                                                    emoji,
                                                    style: const TextStyle(
                                                      fontSize: 20,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      if (isMine &&
                                          m.isForwarded &&
                                          !m.isDeleted)
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          iconSize: 18,
                                          color: tokens.textSecondary,
                                          tooltip: lang.tr(
                                            'Forward',
                                            'ফরওয়ার্ড',
                                          ),
                                          onPressed: () =>
                                              _openForwardPicker(m),
                                          icon: const Icon(
                                            Icons.forward_rounded,
                                          ),
                                        ),
                                      GestureDetector(
                                        onTap: () {
                                          if (_selectedIds.isNotEmpty) {
                                            _toggleSelection(m);
                                          }
                                        },
                                        onLongPress: () => _toggleSelection(m),
                                        child: Container(
                                          margin: const EdgeInsets.only(
                                            bottom: 6,
                                          ),
                                          padding: const EdgeInsets.fromLTRB(
                                            12,
                                            8,
                                            10,
                                            6,
                                          ),
                                          constraints: BoxConstraints(
                                            maxWidth:
                                                MediaQuery.of(
                                                  context,
                                                ).size.width *
                                                0.76,
                                          ),
                                          decoration: BoxDecoration(
                                            color: bubbleColor,
                                            borderRadius: BorderRadius.only(
                                              topLeft: const Radius.circular(
                                                14,
                                              ),
                                              topRight: const Radius.circular(
                                                14,
                                              ),
                                              bottomLeft: Radius.circular(
                                                isMine ? 14 : 4,
                                              ),
                                              bottomRight: Radius.circular(
                                                isMine ? 4 : 14,
                                              ),
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.05,
                                                ),
                                                blurRadius: 2,
                                                offset: const Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              if (m.isForwarded && !m.isDeleted)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 3,
                                                      ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.forward_rounded,
                                                        size: 13,
                                                        color: isDark
                                                            ? Colors.white60
                                                            : const Color(
                                                                0xFF667781,
                                                              ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        lang.tr(
                                                          'Forwarded',
                                                          'ফরওয়ার্ডকৃত',
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                          color: isDark
                                                              ? Colors.white60
                                                              : const Color(
                                                                  0xFF667781,
                                                                ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              if (m.hasReply)
                                                InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  onTap: () => _jumpToMessage(
                                                    m.replyToId,
                                                  ),
                                                  child: Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                          bottom: 6,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: isDark
                                                                ? 0.22
                                                                : 0.05,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                      border: const Border(
                                                        left: BorderSide(
                                                          color: _waEmerald,
                                                          width: 3,
                                                        ),
                                                      ),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          m.replyToSender ?? '',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 11.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color:
                                                                    _waEmerald,
                                                              ),
                                                        ),
                                                        Text(
                                                          m.replyToText ?? '',
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: isDark
                                                                ? Colors.white70
                                                                : const Color(
                                                                    0xFF54656F,
                                                                  ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              if (m.isDeleted)
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.block_rounded,
                                                      size: 14,
                                                      color: isDark
                                                          ? Colors.white54
                                                          : const Color(
                                                              0xFF667781,
                                                            ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      lang.tr(
                                                        'This message was deleted',
                                                        'এই মেসেজটি মুছে ফেলা হয়েছে',
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontStyle:
                                                            FontStyle.italic,
                                                        color: isDark
                                                            ? Colors.white60
                                                            : const Color(
                                                                0xFF667781,
                                                              ),
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              else if (m.isVoice)
                                                VoiceMessageBubble(
                                                  messageId: m.id,
                                                  audioBase64: m.audioBase64!,
                                                  durationSec:
                                                      m.audioDurationSec ?? 1,
                                                  isMine: isMine,
                                                  isDark: isDark,
                                                )
                                              else if (m.isImage)
                                                GestureDetector(
                                                  onTap: () =>
                                                      _openImageViewer(m),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: Image.memory(
                                                      base64Decode(
                                                        m.mediaBase64!,
                                                      ),
                                                      width: 220,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) =>
                                                          const Padding(
                                                            padding:
                                                                EdgeInsets.all(
                                                                  16,
                                                                ),
                                                            child: Icon(
                                                              Icons
                                                                  .broken_image_rounded,
                                                            ),
                                                          ),
                                                    ),
                                                  ),
                                                )
                                              else if (m.isFile)
                                                InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  onTap: () =>
                                                      _saveDocumentToDevice(m),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 8,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: isDark
                                                                ? 0.2
                                                                : 0.05,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .description_rounded,
                                                          color: _waEmerald,
                                                          size: 28,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Flexible(
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Text(
                                                                m.fileName ??
                                                                    m.text,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: TextStyle(
                                                                  fontSize:
                                                                      13.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: isDark
                                                                      ? Colors
                                                                            .white
                                                                      : const Color(
                                                                          0xFF111B21,
                                                                        ),
                                                                ),
                                                              ),
                                                              if (_formatFileSize(
                                                                m.fileSize,
                                                              ).isNotEmpty)
                                                                Text(
                                                                  _formatFileSize(
                                                                    m.fileSize,
                                                                  ),
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    color:
                                                                        isDark
                                                                        ? Colors
                                                                              .white60
                                                                        : const Color(
                                                                            0xFF667781,
                                                                          ),
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Icon(
                                                          Icons
                                                              .download_rounded,
                                                          size: 18,
                                                          color: isDark
                                                              ? Colors.white70
                                                              : const Color(
                                                                  0xFF54656F,
                                                                ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                )
                                              else
                                                Text(
                                                  m.text,
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    color: isDark
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF111B21,
                                                          ),
                                                  ),
                                                ),
                                              if (timeStr.isNotEmpty ||
                                                  isStarred ||
                                                  (isMine && !m.isDeleted)) ...[
                                                const SizedBox(height: 2),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (isStarred) ...[
                                                      const Icon(
                                                        Icons.star_rounded,
                                                        size: 11,
                                                        color: Color(
                                                          0xFFF59E0B,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 3),
                                                    ],
                                                    if (timeStr.isNotEmpty)
                                                      Text(
                                                        timeStr,
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          color: isDark
                                                              ? Colors.white60
                                                              : const Color(
                                                                  0xFF667781,
                                                                ),
                                                        ),
                                                      ),
                                                    if (isMine &&
                                                        !m.isDeleted) ...[
                                                      const SizedBox(width: 3),
                                                      Icon(
                                                        m.id.startsWith(
                                                              'local_',
                                                            )
                                                            ? Icons
                                                                  .schedule_rounded
                                                            : Icons
                                                                  .done_all_rounded,
                                                        size: 13.5,
                                                        color:
                                                            (!m.id.startsWith(
                                                                  'local_',
                                                                ) &&
                                                                _peerLastReadAt !=
                                                                    null &&
                                                                m.createdAt !=
                                                                    null &&
                                                                !m.createdAt!
                                                                    .isAfter(
                                                                      _peerLastReadAt!,
                                                                    ))
                                                            ? _waEmerald
                                                            : (isDark
                                                                  ? Colors
                                                                        .white54
                                                                  : const Color(
                                                                      0xFF667781,
                                                                    )),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (!isMine &&
                                          m.isForwarded &&
                                          !m.isDeleted)
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          iconSize: 18,
                                          color: tokens.textSecondary,
                                          tooltip: lang.tr(
                                            'Forward',
                                            'ফরওয়ার্ড',
                                          ),
                                          onPressed: () =>
                                              _openForwardPicker(m),
                                          icon: const Icon(
                                            Icons.forward_rounded,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (reaction != null)
                                    Transform.translate(
                                      offset: const Offset(0, -4),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF1F2C34)
                                              : Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.08,
                                              ),
                                              blurRadius: 3,
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          reaction,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          if (_peerTyping)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
                child: _TypingIndicatorBubble(isDark: isDark),
              ),
            ),
          SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_replyTo != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                    padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                    decoration: BoxDecoration(
                      color: isDark ? _waInDark : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: const Border(
                        left: BorderSide(color: _waEmerald, width: 4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _replyTo!.senderId == widget.myProfile.id
                                    ? lang.tr('You', 'আপনি')
                                    : _replyTo!.senderName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _waEmerald,
                                ),
                              ),
                              Text(
                                _replyTo!.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(() => _replyTo = null),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? _waInDark : Colors.white,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: _isRecording
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        onPressed: _cancelVoiceRecording,
                                        icon: Icon(
                                          Icons.delete_outline_rounded,
                                          color: tokens.error,
                                          size: 22,
                                        ),
                                        tooltip: lang.tr('Cancel', 'বাতিল'),
                                      ),
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEA0038),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatRecordDuration(_recordSeconds),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          lang.tr(
                                            'Recording... (max 45s)',
                                            'রেকর্ড হচ্ছে... (সর্বোচ্চ ৪৫সে.)',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: tokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      onPressed: _toggleEmojiPicker,
                                      icon: Icon(
                                        _showEmojiPicker
                                            ? Icons.keyboard_rounded
                                            : Icons.emoji_emotions_outlined,
                                        color: tokens.textSecondary,
                                        size: 23,
                                      ),
                                      tooltip: lang.tr('Emoji', 'ইমোজি'),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: _textCtrl,
                                        focusNode: _focusNode,
                                        minLines: 1,
                                        maxLines: 4,
                                        textInputAction: TextInputAction.send,
                                        onSubmitted: (_) => _send(),
                                        decoration: InputDecoration(
                                          hintText: lang.tr(
                                            'Message',
                                            'মেসেজ লিখুন...',
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 12,
                                              ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _openAttachmentSheet,
                                      icon: Transform.rotate(
                                        angle: 0.78,
                                        child: Icon(
                                          Icons.attach_file_rounded,
                                          color: tokens.textSecondary,
                                          size: 22,
                                        ),
                                      ),
                                      tooltip: lang.tr(
                                        'Attach',
                                        'ফাইল সংযুক্তি',
                                      ),
                                    ),
                                    if (!_hasText)
                                      IconButton(
                                        onPressed: () => _pickAndSendImage(
                                          ImageSource.camera,
                                        ),
                                        icon: Icon(
                                          Icons.camera_alt_outlined,
                                          color: tokens.textSecondary,
                                          size: 22,
                                        ),
                                        tooltip: lang.tr('Camera', 'ক্যামেরা'),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(26),
                        onTap: _isRecording
                            ? _stopAndSendVoiceRecording
                            : (_hasText ? _send : _startVoiceRecording),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: _waEmerald,
                            shape: BoxShape.circle,
                          ),
                          child: _sending
                              ? const Padding(
                                  padding: EdgeInsets.all(13),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  (_hasText || _isRecording)
                                      ? Icons.send_rounded
                                      : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showEmojiPicker)
                  Container(
                    height: 235,
                    color: isDark ? _waInDark : const Color(0xFFF0F2F5),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _EmojiTabButton(
                              icon: Icons.emoji_emotions_outlined,
                              selected: _emojiTab == 0,
                              onTap: () => setState(() => _emojiTab = 0),
                            ),
                            _EmojiTabButton(
                              icon: Icons.favorite_border_rounded,
                              selected: _emojiTab == 1,
                              onTap: () => setState(() => _emojiTab = 1),
                            ),
                            _EmojiTabButton(
                              icon: Icons.work_outline_rounded,
                              selected: _emojiTab == 2,
                              onTap: () => setState(() => _emojiTab = 2),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _backspaceText,
                              icon: Icon(
                                Icons.backspace_outlined,
                                size: 20,
                                color: tokens.textSecondary,
                              ),
                              tooltip: lang.tr('Delete', 'মুছুন'),
                            ),
                          ],
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.all(10),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 8,
                                  mainAxisSpacing: 6,
                                  crossAxisSpacing: 4,
                                ),
                            itemCount: _emojiGroups[_emojiTab].length,
                            itemBuilder: (_, idx) {
                              final emoji = _emojiGroups[_emojiTab][idx];
                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _insertEmoji(emoji),
                                child: Center(
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 23),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble({required this.isDark});

  final bool isDark;

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bubbleColor = widget.isDark ? const Color(0xFF202C33) : Colors.white;
    final dotColor = widget.isDark
        ? const Color(0xFF8696A0)
        : const Color(0xFF667781);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(14),
          bottomLeft: Radius.circular(14),
          bottomRight: Radius.circular(14),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: widget.isDark ? 0.25 : 0.06),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final phase = (_ctrl.value - (i * 0.18)) % 1.0;
              final bounce = phase < 0.45
                  ? math.sin((phase / 0.45) * math.pi)
                  : 0.0;
              return Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 4.5),
                child: Transform.translate(
                  offset: Offset(0, -4.0 * bounce),
                  child: Opacity(
                    opacity: 0.45 + (0.55 * bounce),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _EmojiTabButton extends StatelessWidget {
  const _EmojiTabButton({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? const Color(0xFF00A884)
        : context.tokens.textSecondary;
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 22, color: color),
    );
  }
}

class _AttachOption extends StatelessWidget {
  const _AttachOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
