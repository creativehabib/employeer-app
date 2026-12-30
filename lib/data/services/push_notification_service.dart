import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/call_event.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/ios_params.dart';
import 'package:flutter_callkit_incoming/entities/notification_params.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/data/services/call_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';

const String kChatNotificationChannelId = 'chat_messages_channel';
const String kChatNotificationChannelName = 'Chat Messages';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

/// Must be a top-level function for background / terminated FCM delivery.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}

  final data = message.data;
  final type = (data['type'] ?? '').toString();

  if (type == 'incoming_call') {
    await PushNotificationService.showIncomingCallUi(data);
    return;
  }

  if (type == 'call_ended') {
    final callId = (data['callId'] ?? '').toString();
    if (callId.isNotEmpty) {
      try {
        await FlutterCallkitIncoming.endCall(callId);
      } catch (_) {}
    }
    return;
  }

  if (type == 'chat_message') {
    await PushNotificationService.ensureLocalNotificationsInitialized();
    await PushNotificationService.showChatNotification(
      title:
          (data['senderName'] ?? message.notification?.title ?? 'New Message')
              .toString(),
      body: (data['body'] ?? message.notification?.body ?? '').toString(),
      chatId: (data['chatId'] ?? '').toString(),
      senderId: (data['senderId'] ?? '').toString(),
      senderName: (data['senderName'] ?? '').toString(),
    );
  }
}

const String _kPendingCallKey = 'pending_accepted_call_json_v1';

/// Top-level CallKit background handler called when the user taps Accept
/// while the Flutter app is closed or in the background.
@pragma('vm:entry-point')
Future<void> callkitBackgroundHandler(CallEvent event) async {
  if (event is CallEventActionCallAccept) {
    final extra = event.callKitParams.extra ?? <String, dynamic>{};
    final callId = (extra['callId'] ?? event.callKitParams.id).toString();
    if (callId.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _kPendingCallKey,
          jsonEncode({
            ...extra,
            'callId': callId,
            'acceptedAtMs': DateTime.now().millisecondsSinceEpoch,
          }),
        );
      } catch (_) {}
    }
  }
}

/// Manages FCM tokens, closed-app full-screen incoming call UI (CallKit),
/// and chat message push notifications.
class PushNotificationService {
  static bool _initialized = false;
  static bool _localInitialized = false;
  static StreamSubscription<String>? _tokenRefreshSub;
  static StreamSubscription<RemoteMessage>? _foregroundSub;
  static StreamSubscription<RemoteMessage>? _openedAppSub;
  static StreamSubscription<CallEvent?>? _callkitSub;
  static String? _boundUid;
  static void Function(Map<String, dynamic> data)? _onCallAccepted;
  static Map<String, dynamic>? _pendingAcceptedCall;
  static void Function(Map<String, dynamic> data)? _onChatNotificationTapped;
  static Map<String, dynamic>? _pendingChatOpen;
  static String? _cachedWorkerUrl;
  static DateTime? _workerUrlFetchedAt;
  static const String _permPromptedKey = 'call_push_perms_prompted_v2';

  /// Prompts users once for notification, background battery, full-screen
  /// incoming call intent (Android 14+), and display-over-other-apps
  /// permissions so closed-app calls pop up over any screen like WhatsApp.
  static Future<void> requestBackgroundCallPermissionsOnce() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyPrompted = prefs.getBool(_permPromptedKey) ?? false;

      final notifStatus = await Permission.notification.status;
      if (!notifStatus.isGranted) {
        await Permission.notification.request();
      }

      if (!alreadyPrompted) {
        await prefs.setBool(_permPromptedKey, true);

        final batteryStatus =
            await Permission.ignoreBatteryOptimizations.status;
        if (!batteryStatus.isGranted) {
          await Permission.ignoreBatteryOptimizations.request();
        }

        try {
          final canFull = await FlutterCallkitIncoming.canUseFullScreenIntent();
          if (!canFull) {
            await FlutterCallkitIncoming.requestFullIntentPermission();
          }
        } catch (_) {}

        try {
          final overlayStatus = await Permission.systemAlertWindow.status;
          if (!overlayStatus.isGranted) {
            await Permission.systemAlertWindow.request();
          }
        } catch (_) {}
      }
    } catch (_) {
      // Never block UI startup if a device OEM restricts these intents.
    }
  }

  /// Fast check used at startup to skip the welcome splash screen when
  /// launching directly from an accepted call or a tapped chat notification.
  static Future<bool> hasPendingLaunchIntent() async {
    if (_pendingAcceptedCall != null || _pendingChatOpen != null) return true;
    if (kIsWeb) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final saved = prefs.getString(_kPendingCallKey);
      if (saved != null && saved.isNotEmpty) return true;
    } catch (_) {}
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final call in calls) {
        if (call.isAccepted) return true;
      }
    } catch (_) {}
    try {
      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null && initialMsg.data['type'] == 'chat_message') {
        _pendingChatOpen = Map<String, dynamic>.from(initialMsg.data);
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Clears any buffered accepted call and dismisses active CallKit UI so
  /// closed/ended calls never reappear as "Connected" on next app launch.
  static Future<void> clearPendingAndActiveCalls([String? callId]) async {
    _pendingAcceptedCall = null;
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kPendingCallKey);
    } catch (_) {}
    try {
      if (callId != null && callId.isNotEmpty) {
        await FlutterCallkitIncoming.endCall(callId);
      }
      await FlutterCallkitIncoming.endAllCalls();
    } catch (_) {}
  }

  /// Checks if the user tapped "Accept" on a full-screen CallKit call while
  /// the app was killed/closed and returns its call metadata once.
  static Future<Map<String, dynamic>?> consumePendingAcceptedCall() async {
    if (_pendingAcceptedCall != null) {
      final data = _pendingAcceptedCall;
      _pendingAcceptedCall = null;
      return data;
    }
    if (kIsWeb) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final saved = prefs.getString(_kPendingCallKey);
      if (saved != null && saved.isNotEmpty) {
        await prefs.remove(_kPendingCallKey);
        final decoded = jsonDecode(saved);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final acceptedAtMs = (map['acceptedAtMs'] as num?)?.toInt() ?? 0;
          final ageSec =
              (DateTime.now().millisecondsSinceEpoch - acceptedAtMs) ~/ 1000;
          if (acceptedAtMs == 0 || ageSec <= 30) {
            return map;
          }
        }
      }
    } catch (_) {}
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final call in calls) {
        final extra = call.extra ?? <String, dynamic>{};
        final callId = (extra['callId'] ?? call.id).toString();
        if (callId.isNotEmpty && call.isAccepted) {
          return {...extra, 'callId': callId};
        }
      }
    } catch (_) {}
    return null;
  }

  /// Sets a callback invoked when the user accepts an incoming call from
  /// the OS full-screen CallKit UI.
  static set onCallAccepted(void Function(Map<String, dynamic> data)? cb) {
    _onCallAccepted = cb;
  }

  /// Sets a callback invoked when the user taps a chat message notification.
  static set onChatNotificationTapped(
    void Function(Map<String, dynamic> data)? cb,
  ) {
    _onChatNotificationTapped = cb;
  }

  /// Returns and clears a pending chat notification tap that launched the app
  /// from a closed/terminated state.
  static Future<Map<String, dynamic>?> consumePendingChatOpen() async {
    if (_pendingChatOpen != null) {
      final data = _pendingChatOpen;
      _pendingChatOpen = null;
      return data;
    }
    if (kIsWeb) return null;
    try {
      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null && initialMsg.data['type'] == 'chat_message') {
        return Map<String, dynamic>.from(initialMsg.data);
      }
    } catch (_) {}
    return null;
  }

  static void _dispatchChatOpen(Map<String, dynamic> data) {
    final senderId = (data['senderId'] ?? '').toString();
    if (senderId.isEmpty) return;
    final cb = _onChatNotificationTapped;
    if (cb != null) {
      cb(data);
    } else {
      _pendingChatOpen = data;
    }
  }

  static Future<void> ensureLocalNotificationsInitialized() async {
    if (_localInitialized || kIsWeb) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    try {
      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final raw = response.payload;
          if (raw == null || raw.isEmpty) return;
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map) {
              _dispatchChatOpen(Map<String, dynamic>.from(decoded));
            }
          } catch (_) {}
        },
      );
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          kChatNotificationChannelId,
          kChatNotificationChannelName,
          description: 'Incoming colleague chat messages',
          importance: Importance.high,
          playSound: true,
        ),
      );
      _localInitialized = true;
    } catch (_) {}
  }

  /// Initializes Firebase Messaging, background handler, local notification
  /// channels, and CallKit event listeners. Safe to call once at startup.
  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      try {
        await FlutterCallkitIncoming.onBackgroundMessage(
          callkitBackgroundHandler,
        );
      } catch (_) {}
      await ensureLocalNotificationsInitialized();
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _foregroundSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen((message) async {
        final data = message.data;
        final type = (data['type'] ?? '').toString();
        if (type == 'chat_message') {
          await showChatNotification(
            title:
                (data['senderName'] ??
                        message.notification?.title ??
                        'New Message')
                    .toString(),
            body: (data['body'] ?? message.notification?.body ?? '').toString(),
            chatId: (data['chatId'] ?? '').toString(),
            senderId: (data['senderId'] ?? '').toString(),
            senderName: (data['senderName'] ?? '').toString(),
          );
        }
      });

      _openedAppSub?.cancel();
      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final data = message.data;
        if ((data['type'] ?? '').toString() == 'chat_message') {
          _dispatchChatOpen(Map<String, dynamic>.from(data));
        }
      });

      _callkitSub?.cancel();
      _callkitSub = FlutterCallkitIncoming.onEvent.listen((event) async {
        if (event == null) return;
        switch (event) {
          case CallEventActionCallAccept(:final callKitParams):
            final extra = callKitParams.extra ?? <String, dynamic>{};
            final callId = (extra['callId'] ?? callKitParams.id).toString();
            if (callId.isNotEmpty) {
              final payload = {...extra, 'callId': callId};
              final cb = _onCallAccepted;
              if (cb != null) {
                cb(payload);
              } else {
                _pendingAcceptedCall = payload;
              }
            }
          case CallEventActionCallDecline(:final callKitParams):
            final extra = callKitParams.extra ?? <String, dynamic>{};
            final callId = (extra['callId'] ?? callKitParams.id).toString();
            if (callId.isNotEmpty) {
              try {
                await CallService.updateStatus(callId, CallStatus.rejected);
              } catch (_) {}
            }
          default:
            break;
        }
      });
    } catch (_) {
      // Never crash app startup if Firebase Messaging is unavailable.
    }
  }

  /// Displays the WhatsApp-style full-screen incoming call UI with the
  /// device's default system ringtone.
  static Future<void> showIncomingCallUi(Map<String, dynamic> data) async {
    final callId = (data['callId'] ?? '').toString();
    if (callId.isEmpty) return;
    final callerName = (data['callerName'] ?? 'Colleague').toString();
    final callerPhoto = (data['callerPhoto'] ?? '').toString();
    final isVideo =
        data['isVideo'] == true || data['isVideo'].toString() == 'true';

    final params = CallKitParams(
      id: callId,
      nameCaller: callerName,
      appName: 'Service Companion',
      avatar: callerPhoto.isNotEmpty ? callerPhoto : null,
      handle: isVideo ? 'Incoming Video Call' : 'Incoming Voice Call',
      type: isVideo ? 1 : 0,
      duration: 45000,
      missedCallNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: false,
        subtitle: 'Missed call',
        callbackText: 'Call back',
      ),
      extra: data,
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        isShowCallID: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#0B1F3A',
        actionColor: '#00A884',
        textColor: '#FFFFFF',
        incomingCallNotificationChannelName: 'Incoming Calls',
        missedCallNotificationChannelName: 'Missed Calls',
        isShowFullLockedScreen: true,
        isFullScreen: true,
        textAccept: 'Accept',
        textDecline: 'Decline',
      ),
      ios: const IOSParams(
        iconName: 'AppIcon',
        handleType: 'generic',
        supportsVideo: true,
      ),
    );
    try {
      await FlutterCallkitIncoming.showCallkitIncoming(params);
    } catch (_) {}
  }

  /// Displays a heads-up chat notification on the high-importance channel.
  static Future<void> showChatNotification({
    required String title,
    required String body,
    String chatId = '',
    String senderId = '',
    String senderName = '',
  }) async {
    if (kIsWeb || body.trim().isEmpty) return;
    try {
      final id = chatId.isNotEmpty
          ? chatId.hashCode & 0x7FFFFFFF
          : DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF;
      final payload = jsonEncode({
        'type': 'chat_message',
        'chatId': chatId,
        'senderId': senderId,
        'senderName': senderName.isNotEmpty ? senderName : title,
      });
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            kChatNotificationChannelId,
            kChatNotificationChannelName,
            channelDescription: 'Incoming colleague chat messages',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
        ),
        payload: payload,
      );
    } catch (_) {}
  }

  /// Registers the current device's FCM token under `user_tokens/{uid}` so
  /// Cloud Functions can reach this user even when the app is closed.
  static Future<void> syncTokenForUser(String uid) async {
    if (kIsWeb || uid.trim().isEmpty) return;
    _boundUid = uid;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(uid, token);
      }
      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
        newToken,
      ) async {
        final targetUid = _boundUid;
        if (targetUid != null && newToken.isNotEmpty) {
          await _saveToken(targetUid, newToken);
        }
      });
    } catch (_) {}
  }

  static Future<void> _saveToken(String uid, String token) async {
    try {
      await FirebaseFirestore.instance.collection('user_tokens').doc(uid).set({
        'tokens': FieldValue.arrayUnion([token]),
        'platform': 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Loads the optional free Cloudflare Worker push URL from Firestore
  /// `app_config/push` (`workerUrl` string field) so push works without Blaze.
  static Future<String?> _loadWorkerUrl() async {
    final now = DateTime.now();
    if (_workerUrlFetchedAt != null &&
        now.difference(_workerUrlFetchedAt!).inMinutes < 10) {
      return _cachedWorkerUrl;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('push')
          .get();
      final url = (doc.data()?['workerUrl'] ?? '').toString().trim();
      _cachedWorkerUrl = url.startsWith('https://') ? url : null;
      _workerUrlFetchedAt = now;
      return _cachedWorkerUrl;
    } catch (_) {
      return _cachedWorkerUrl;
    }
  }

  /// Dispatches a closed-app push notification via the free Cloudflare Worker
  /// if configured in Firestore `app_config/push`. Never throws.
  static Future<void> dispatchPush(Map<String, dynamic> payload) async {
    if (kIsWeb) return;
    try {
      final workerUrl = await _loadWorkerUrl();
      if (workerUrl == null || workerUrl.isEmpty) return;
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null || idToken.isEmpty) return;

      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      try {
        final req = await client.postUrl(Uri.parse(workerUrl));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
        req.add(utf8.encode(jsonEncode(payload)));
        final res = await req.close().timeout(const Duration(seconds: 8));
        await res.drain<void>();
      } finally {
        client.close();
      }
    } catch (_) {
      // Push dispatch is best-effort and must never block chat/call flows.
    }
  }

  /// Removes this device's FCM token on sign-out so the logged-out device
  /// stops receiving private calls or message notifications.
  static Future<void> clearTokenOnSignOut(String uid) async {
    if (kIsWeb || uid.trim().isEmpty) return;
    _boundUid = null;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await FirebaseFirestore.instance.collection('user_tokens').doc(uid).set(
          {
            'tokens': FieldValue.arrayRemove([token]),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    } catch (_) {}
  }
}
