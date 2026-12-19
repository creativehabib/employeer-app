import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GovtHolidayEntry {
  const GovtHolidayEntry({
    required this.id,
    required this.date,
    required this.title,
    this.category = 'General',
    this.days = 1,
  });

  final String id;
  final DateTime date;
  final String title;
  final String category; // Public | Executive | Optional
  final int days;

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': DateTime(date.year, date.month, date.day).toIso8601String(),
    'title': title,
    'category': category,
    'days': days.clamp(1, 30),
  };

  factory GovtHolidayEntry.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date']?.toString() ?? '';
    final parsed = DateTime.tryParse(rawDate) ?? DateTime(2026, 1, 1);
    return GovtHolidayEntry(
      id: map['id']?.toString() ?? 'gh_${parsed.millisecondsSinceEpoch}',
      date: DateTime(parsed.year, parsed.month, parsed.day),
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'General',
      days: ((map['days'] as num?)?.toInt() ?? 1).clamp(1, 30),
    );
  }
}

/// Manages global Bangladesh Government Holidays published by Admins to
/// Firestore `/app_config/govt_holidays`, with offline SharedPreferences cache.
class GovtHolidaysService {
  GovtHolidaysService._();

  static const String _cacheKey = 'global_govt_holidays_cache_v1';

  static bool get _firebaseReady => Firebase.apps.isNotEmpty;

  static Future<List<GovtHolidayEntry>> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(GovtHolidayEntry.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveCache(List<GovtHolidayEntry> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode(items.map((e) => e.toMap()).toList()),
      );
    } catch (_) {}
  }

  /// Fetches the latest global holiday list from Firestore `/app_config/govt_holidays`
  /// with local cache fallback.
  static Future<List<GovtHolidayEntry>> fetchRemote() async {
    if (!_firebaseReady) return loadCached();
    try {
      final ref = FirebaseFirestore.instance
          .collection('app_config')
          .doc('govt_holidays');
      DocumentSnapshot<Map<String, dynamic>> doc;
      try {
        doc = await ref.get(const GetOptions(source: Source.server));
      } catch (_) {
        doc = await ref.get();
      }
      if (doc.exists && doc.data() != null) {
        final rawItems = doc.data()!['items'];
        if (rawItems is List) {
          final parsed = rawItems
              .whereType<Map>()
              .map(
                (m) => GovtHolidayEntry.fromMap(Map<String, dynamic>.from(m)),
              )
              .toList();
          await _saveCache(parsed);
          return parsed;
        }
      }
    } catch (_) {}
    return loadCached();
  }

  /// Admin Panel: saves the complete global government holiday list locally
  /// and publishes it to Firestore `/app_config/govt_holidays`.
  static Future<({bool syncedToCloud, String? cloudError})> publishHolidays(
    List<GovtHolidayEntry> items,
  ) async {
    await _saveCache(items);
    if (!_firebaseReady) {
      return (syncedToCloud: false, cloudError: null);
    }
    try {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('govt_holidays')
          .set({
            'items': items.map((e) => e.toMap()).toList(),
            'updatedAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));
      return (syncedToCloud: true, cloudError: null);
    } on FirebaseException catch (e) {
      return (
        syncedToCloud: false,
        cloudError: e.code == 'permission-denied'
            ? 'Firestore permission denied. Publish updated firestore.rules & ensure role is admin.'
            : (e.message ?? e.code),
      );
    } catch (e) {
      return (syncedToCloud: false, cloudError: e.toString());
    }
  }
}
