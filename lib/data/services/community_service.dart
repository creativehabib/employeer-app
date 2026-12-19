import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';

/// Manages safe public profiles under `/public_profiles/{uid}` for the
/// Community & Colleagues directory, plus native Call / WhatsApp / SMS / Email
/// intent launching (zero extra packages needed).
class CommunityService {
  CommunityService._();

  static const MethodChannel _channel = MethodChannel(
    'com.example.employeer_app/updater',
  );
  static const String _cacheKey = 'community_profiles_cache_v1';
  static const String _showPhonePrefPrefix = 'community_show_phone_';

  static bool get _firebaseReady => Firebase.apps.isNotEmpty;

  static Future<bool> loadShowPhonePreference(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('$_showPhonePrefPrefix$uid') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> saveShowPhonePreference(String uid, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_showPhonePrefPrefix$uid', value);
    } catch (_) {}
  }

  static Future<List<CommunityProfile>> loadCachedProfiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CommunityProfile.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveCache(List<CommunityProfile> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode(items.map((e) => e.toMap()).toList()),
      );
    } catch (_) {}
  }

  /// Publishes or updates the signed-in user's safe public profile in
  /// `/public_profiles/{uid}`. Never writes salary, loan, or leave data.
  static Future<({bool syncedToCloud, String? cloudError})> syncMyPublicProfile(
    EmployeeProfile profile, {
    required bool showPhone,
  }) async {
    await saveShowPhonePreference(profile.id, showPhone);
    final pub = CommunityProfile.fromEmployeeProfile(
      profile,
      showPhone: showPhone,
    );
    if (!_firebaseReady) {
      return (syncedToCloud: false, cloudError: null);
    }
    try {
      await FirebaseFirestore.instance
          .collection('public_profiles')
          .doc(profile.id)
          .set(pub.toMap(), SetOptions(merge: true));
      return (syncedToCloud: true, cloudError: null);
    } on FirebaseException catch (e) {
      return (
        syncedToCloud: false,
        cloudError: e.code == 'permission-denied'
            ? 'Firestore permission denied. Publish updated firestore.rules.'
            : (e.message ?? e.code),
      );
    } catch (e) {
      return (syncedToCloud: false, cloudError: e.toString());
    }
  }

  /// Admin Panel helper: publishes safe non-financial copies of existing
  /// [employees] into `/public_profiles/{uid}` so previously registered users
  /// appear immediately in Community & Colleagues.
  static Future<({int syncedCount, String? cloudError})> syncAllFromEmployees(
    List<EmployeeProfile> employees,
  ) async {
    if (!_firebaseReady) {
      return (syncedCount: 0, cloudError: 'Cloud service is not initialized.');
    }
    var count = 0;
    try {
      for (final emp in employees) {
        if (emp.id.isEmpty || emp.fullName.trim().isEmpty) continue;
        final pub = CommunityProfile.fromEmployeeProfile(
          emp,
          showPhone: emp.phone.trim().isNotEmpty,
        );
        await FirebaseFirestore.instance
            .collection('public_profiles')
            .doc(emp.id)
            .set(pub.toMap(), SetOptions(merge: true));
        count += 1;
      }
      return (syncedCount: count, cloudError: null);
    } on FirebaseException catch (e) {
      return (
        syncedCount: count,
        cloudError: e.code == 'permission-denied'
            ? 'Firestore permission denied. Publish updated firestore.rules.'
            : (e.message ?? e.code),
      );
    } catch (e) {
      return (syncedCount: count, cloudError: e.toString());
    }
  }

  /// Fetches up to 100 public profiles from `/public_profiles` (Spark Free
  /// tier friendly) with local cache fallback.
  static Future<List<CommunityProfile>> fetchProfiles() async {
    if (!_firebaseReady) return loadCachedProfiles();
    try {
      final snap = await FirebaseFirestore.instance
          .collection('public_profiles')
          .limit(100)
          .get();
      final list = snap.docs
          .map((d) => CommunityProfile.fromMap(d.data()))
          .where((p) => p.uid.isNotEmpty && p.fullName.isNotEmpty)
          .toList();
      await _saveCache(list);
      return list;
    } catch (_) {
      return loadCachedProfiles();
    }
  }

  /// Normalizes a Bangladesh phone number (e.g. `017XXXXXXXX` → `88017XXXXXXXX`)
  /// for WhatsApp `wa.me` links.
  static String normalizeBdPhoneForWhatsApp(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880')) return digits;
    if (digits.startsWith('0')) return '88$digits';
    return digits;
  }

  static Future<bool> openExternalUrl(String url) async {
    try {
      final ok = await _channel.invokeMethod<bool>('openExternalUrl', {
        'url': url,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> launchCall(String phone) =>
      openExternalUrl('tel:${phone.trim()}');

  static Future<bool> launchSms(String phone) =>
      openExternalUrl('sms:${phone.trim()}');

  static Future<bool> launchWhatsApp(String phone) {
    final normalized = normalizeBdPhoneForWhatsApp(phone);
    return openExternalUrl('https://wa.me/$normalized');
  }

  static Future<bool> launchEmail(String email) =>
      openExternalUrl('mailto:${email.trim()}');
}
