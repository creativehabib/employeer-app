import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

class BdDivision {
  const BdDivision({
    required this.id,
    required this.nameEn,
    required this.nameBn,
  });

  final String id;
  final String nameEn;
  final String nameBn;

  String label(bool isBn) => isBn ? nameBn : nameEn;
}

class BdDistrict {
  const BdDistrict({
    required this.id,
    required this.divisionId,
    required this.nameEn,
    required this.nameBn,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String divisionId;
  final String nameEn;
  final String nameBn;
  final double latitude;
  final double longitude;

  String label(bool isBn) => isBn ? nameBn : nameEn;
}

/// Provides Bangladesh's 8 divisions, all 64 districts with coordinates (offline
/// built-in), and upazilas fetched dynamically from the public BD API
/// (`https://bdapis.com/api/v1.2/district/{name}`) with SharedPreferences cache.
class BdLocationService {
  BdLocationService._();

  static const String _upazilaCachePrefix = 'bd_upazilas_cache_';

  static const List<BdDivision> divisions = [
    BdDivision(id: 'dhaka', nameEn: 'Dhaka', nameBn: 'ঢাকা'),
    BdDivision(id: 'chattogram', nameEn: 'Chattogram', nameBn: 'চট্টগ্রাম'),
    BdDivision(id: 'rajshahi', nameEn: 'Rajshahi', nameBn: 'রাজশাহী'),
    BdDivision(id: 'khulna', nameEn: 'Khulna', nameBn: 'খুলনা'),
    BdDivision(id: 'barishal', nameEn: 'Barishal', nameBn: 'বরিশাল'),
    BdDivision(id: 'sylhet', nameEn: 'Sylhet', nameBn: 'সিলেট'),
    BdDivision(id: 'rangpur', nameEn: 'Rangpur', nameBn: 'রংপুর'),
    BdDivision(id: 'mymensingh', nameEn: 'Mymensingh', nameBn: 'ময়মনসিংহ'),
  ];

  static const List<BdDistrict> districts = [
    // Dhaka Division (13)
    BdDistrict(
      id: 'dhaka',
      divisionId: 'dhaka',
      nameEn: 'Dhaka',
      nameBn: 'ঢাকা',
      latitude: 23.8103,
      longitude: 90.4125,
    ),
    BdDistrict(
      id: 'faridpur',
      divisionId: 'dhaka',
      nameEn: 'Faridpur',
      nameBn: 'ফরিদপুর',
      latitude: 23.6071,
      longitude: 89.8429,
    ),
    BdDistrict(
      id: 'gazipur',
      divisionId: 'dhaka',
      nameEn: 'Gazipur',
      nameBn: 'গাজীপুর',
      latitude: 23.9999,
      longitude: 90.4203,
    ),
    BdDistrict(
      id: 'gopalganj',
      divisionId: 'dhaka',
      nameEn: 'Gopalganj',
      nameBn: 'গোপালগঞ্জ',
      latitude: 23.0051,
      longitude: 89.8266,
    ),
    BdDistrict(
      id: 'kishoreganj',
      divisionId: 'dhaka',
      nameEn: 'Kishoreganj',
      nameBn: 'কিশোরগঞ্জ',
      latitude: 24.4449,
      longitude: 90.7766,
    ),
    BdDistrict(
      id: 'madaripur',
      divisionId: 'dhaka',
      nameEn: 'Madaripur',
      nameBn: 'মাদারীপুর',
      latitude: 23.1641,
      longitude: 90.1897,
    ),
    BdDistrict(
      id: 'manikganj',
      divisionId: 'dhaka',
      nameEn: 'Manikganj',
      nameBn: 'মানিকগঞ্জ',
      latitude: 23.8644,
      longitude: 90.0047,
    ),
    BdDistrict(
      id: 'munshiganj',
      divisionId: 'dhaka',
      nameEn: 'Munshiganj',
      nameBn: 'মুন্সিগঞ্জ',
      latitude: 23.5422,
      longitude: 90.5305,
    ),
    BdDistrict(
      id: 'narayanganj',
      divisionId: 'dhaka',
      nameEn: 'Narayanganj',
      nameBn: 'নারায়ণগঞ্জ',
      latitude: 23.6238,
      longitude: 90.5000,
    ),
    BdDistrict(
      id: 'narsingdi',
      divisionId: 'dhaka',
      nameEn: 'Narsingdi',
      nameBn: 'নরসিংদী',
      latitude: 23.9322,
      longitude: 90.7151,
    ),
    BdDistrict(
      id: 'rajbari',
      divisionId: 'dhaka',
      nameEn: 'Rajbari',
      nameBn: 'রাজবাড়ী',
      latitude: 23.7574,
      longitude: 89.6445,
    ),
    BdDistrict(
      id: 'shariatpur',
      divisionId: 'dhaka',
      nameEn: 'Shariatpur',
      nameBn: 'শরীয়তপুর',
      latitude: 23.2423,
      longitude: 90.4348,
    ),
    BdDistrict(
      id: 'tangail',
      divisionId: 'dhaka',
      nameEn: 'Tangail',
      nameBn: 'টাঙ্গাইল',
      latitude: 24.2513,
      longitude: 89.9167,
    ),

    // Chattogram Division (11)
    BdDistrict(
      id: 'bandarban',
      divisionId: 'chattogram',
      nameEn: 'Bandarban',
      nameBn: 'বান্দরবান',
      latitude: 22.1953,
      longitude: 92.2184,
    ),
    BdDistrict(
      id: 'brahmanbaria',
      divisionId: 'chattogram',
      nameEn: 'Brahmanbaria',
      nameBn: 'ব্রাহ্মণবাড়িয়া',
      latitude: 23.9571,
      longitude: 91.1119,
    ),
    BdDistrict(
      id: 'chandpur',
      divisionId: 'chattogram',
      nameEn: 'Chandpur',
      nameBn: 'চাঁদপুর',
      latitude: 23.2333,
      longitude: 90.6713,
    ),
    BdDistrict(
      id: 'chattogram',
      divisionId: 'chattogram',
      nameEn: 'Chattogram',
      nameBn: 'চট্টগ্রাম',
      latitude: 22.3569,
      longitude: 91.7832,
    ),
    BdDistrict(
      id: 'coxsbazar',
      divisionId: 'chattogram',
      nameEn: "Cox's Bazar",
      nameBn: 'কক্সবাজার',
      latitude: 21.4272,
      longitude: 92.0058,
    ),
    BdDistrict(
      id: 'cumilla',
      divisionId: 'chattogram',
      nameEn: 'Cumilla',
      nameBn: 'কুমিল্লা',
      latitude: 23.4607,
      longitude: 91.1809,
    ),
    BdDistrict(
      id: 'feni',
      divisionId: 'chattogram',
      nameEn: 'Feni',
      nameBn: 'ফেনী',
      latitude: 23.0159,
      longitude: 91.3976,
    ),
    BdDistrict(
      id: 'khagrachari',
      divisionId: 'chattogram',
      nameEn: 'Khagrachari',
      nameBn: 'খাগড়াছড়ি',
      latitude: 23.1193,
      longitude: 91.9847,
    ),
    BdDistrict(
      id: 'lakshmipur',
      divisionId: 'chattogram',
      nameEn: 'Lakshmipur',
      nameBn: 'লক্ষ্মীপুর',
      latitude: 22.9447,
      longitude: 90.8282,
    ),
    BdDistrict(
      id: 'noakhali',
      divisionId: 'chattogram',
      nameEn: 'Noakhali',
      nameBn: 'নোয়াখালী',
      latitude: 22.8696,
      longitude: 91.0994,
    ),
    BdDistrict(
      id: 'rangamati',
      divisionId: 'chattogram',
      nameEn: 'Rangamati',
      nameBn: 'রাঙ্গামাটি',
      latitude: 22.7324,
      longitude: 92.2985,
    ),

    // Rajshahi Division (8)
    BdDistrict(
      id: 'bogura',
      divisionId: 'rajshahi',
      nameEn: 'Bogura',
      nameBn: 'বগুড়া',
      latitude: 24.8465,
      longitude: 89.3776,
    ),
    BdDistrict(
      id: 'chapainawabganj',
      divisionId: 'rajshahi',
      nameEn: 'Chapainawabganj',
      nameBn: 'চাঁপাইনবাবগঞ্জ',
      latitude: 24.5965,
      longitude: 88.2775,
    ),
    BdDistrict(
      id: 'joypurhat',
      divisionId: 'rajshahi',
      nameEn: 'Joypurhat',
      nameBn: 'জয়পুরহাট',
      latitude: 25.0968,
      longitude: 89.0227,
    ),
    BdDistrict(
      id: 'naogaon',
      divisionId: 'rajshahi',
      nameEn: 'Naogaon',
      nameBn: 'নওগাঁ',
      latitude: 24.7936,
      longitude: 88.9318,
    ),
    BdDistrict(
      id: 'natore',
      divisionId: 'rajshahi',
      nameEn: 'Natore',
      nameBn: 'নাটোর',
      latitude: 24.4206,
      longitude: 89.0003,
    ),
    BdDistrict(
      id: 'pabna',
      divisionId: 'rajshahi',
      nameEn: 'Pabna',
      nameBn: 'পাবনা',
      latitude: 24.0064,
      longitude: 89.2372,
    ),
    BdDistrict(
      id: 'rajshahi',
      divisionId: 'rajshahi',
      nameEn: 'Rajshahi',
      nameBn: 'রাজশাহী',
      latitude: 24.3745,
      longitude: 88.6042,
    ),
    BdDistrict(
      id: 'sirajganj',
      divisionId: 'rajshahi',
      nameEn: 'Sirajganj',
      nameBn: 'সিরাজগঞ্জ',
      latitude: 24.4534,
      longitude: 89.7007,
    ),

    // Khulna Division (10)
    BdDistrict(
      id: 'bagerhat',
      divisionId: 'khulna',
      nameEn: 'Bagerhat',
      nameBn: 'বাগেরহাট',
      latitude: 22.6516,
      longitude: 89.7859,
    ),
    BdDistrict(
      id: 'chuadanga',
      divisionId: 'khulna',
      nameEn: 'Chuadanga',
      nameBn: 'চুয়াডাঙ্গা',
      latitude: 23.6402,
      longitude: 88.8418,
    ),
    BdDistrict(
      id: 'jashore',
      divisionId: 'khulna',
      nameEn: 'Jashore',
      nameBn: 'যশোর',
      latitude: 23.1664,
      longitude: 89.2081,
    ),
    BdDistrict(
      id: 'jhenaidah',
      divisionId: 'khulna',
      nameEn: 'Jhenaidah',
      nameBn: 'ঝিনাইদহ',
      latitude: 23.5448,
      longitude: 89.1539,
    ),
    BdDistrict(
      id: 'khulna',
      divisionId: 'khulna',
      nameEn: 'Khulna',
      nameBn: 'খুলনা',
      latitude: 22.8456,
      longitude: 89.5403,
    ),
    BdDistrict(
      id: 'kushtia',
      divisionId: 'khulna',
      nameEn: 'Kushtia',
      nameBn: 'কুষ্টিয়া',
      latitude: 23.9013,
      longitude: 89.1205,
    ),
    BdDistrict(
      id: 'magura',
      divisionId: 'khulna',
      nameEn: 'Magura',
      nameBn: 'মাগুরা',
      latitude: 23.4873,
      longitude: 89.4199,
    ),
    BdDistrict(
      id: 'meherpur',
      divisionId: 'khulna',
      nameEn: 'Meherpur',
      nameBn: 'মেহেরপুর',
      latitude: 23.7622,
      longitude: 88.6318,
    ),
    BdDistrict(
      id: 'narail',
      divisionId: 'khulna',
      nameEn: 'Narail',
      nameBn: 'নড়াইল',
      latitude: 23.1725,
      longitude: 89.5127,
    ),
    BdDistrict(
      id: 'satkhira',
      divisionId: 'khulna',
      nameEn: 'Satkhira',
      nameBn: 'সাতক্ষীরা',
      latitude: 22.7185,
      longitude: 89.0705,
    ),

    // Barishal Division (6)
    BdDistrict(
      id: 'barguna',
      divisionId: 'barishal',
      nameEn: 'Barguna',
      nameBn: 'বরগুনা',
      latitude: 22.1592,
      longitude: 90.1256,
    ),
    BdDistrict(
      id: 'barishal',
      divisionId: 'barishal',
      nameEn: 'Barishal',
      nameBn: 'বরিশাল',
      latitude: 22.7010,
      longitude: 90.3535,
    ),
    BdDistrict(
      id: 'bhola',
      divisionId: 'barishal',
      nameEn: 'Bhola',
      nameBn: 'ভোলা',
      latitude: 22.6859,
      longitude: 90.6482,
    ),
    BdDistrict(
      id: 'jhalokati',
      divisionId: 'barishal',
      nameEn: 'Jhalokati',
      nameBn: 'ঝালকাঠি',
      latitude: 22.6406,
      longitude: 90.1987,
    ),
    BdDistrict(
      id: 'patuakhali',
      divisionId: 'barishal',
      nameEn: 'Patuakhali',
      nameBn: 'পটুয়াখালী',
      latitude: 22.3596,
      longitude: 90.3299,
    ),
    BdDistrict(
      id: 'pirojpur',
      divisionId: 'barishal',
      nameEn: 'Pirojpur',
      nameBn: 'পিরোজপুর',
      latitude: 22.5841,
      longitude: 89.9720,
    ),

    // Sylhet Division (4)
    BdDistrict(
      id: 'habiganj',
      divisionId: 'sylhet',
      nameEn: 'Habiganj',
      nameBn: 'হবিগঞ্জ',
      latitude: 24.3749,
      longitude: 91.4155,
    ),
    BdDistrict(
      id: 'moulvibazar',
      divisionId: 'sylhet',
      nameEn: 'Moulvibazar',
      nameBn: 'মৌলভীবাজার',
      latitude: 24.4829,
      longitude: 91.7774,
    ),
    BdDistrict(
      id: 'sunamganj',
      divisionId: 'sylhet',
      nameEn: 'Sunamganj',
      nameBn: 'সুনামগঞ্জ',
      latitude: 25.0658,
      longitude: 91.3950,
    ),
    BdDistrict(
      id: 'sylhet',
      divisionId: 'sylhet',
      nameEn: 'Sylhet',
      nameBn: 'সিলেট',
      latitude: 24.8949,
      longitude: 91.8687,
    ),

    // Rangpur Division (8)
    BdDistrict(
      id: 'dinajpur',
      divisionId: 'rangpur',
      nameEn: 'Dinajpur',
      nameBn: 'দিনাজপুর',
      latitude: 25.6217,
      longitude: 88.6354,
    ),
    BdDistrict(
      id: 'gaibandha',
      divisionId: 'rangpur',
      nameEn: 'Gaibandha',
      nameBn: 'গাইবান্ধা',
      latitude: 25.3288,
      longitude: 89.5281,
    ),
    BdDistrict(
      id: 'kurigram',
      divisionId: 'rangpur',
      nameEn: 'Kurigram',
      nameBn: 'কুড়িগ্রাম',
      latitude: 25.8054,
      longitude: 89.6362,
    ),
    BdDistrict(
      id: 'lalmonirhat',
      divisionId: 'rangpur',
      nameEn: 'Lalmonirhat',
      nameBn: 'লালমনিরহাট',
      latitude: 25.9923,
      longitude: 89.2847,
    ),
    BdDistrict(
      id: 'nilphamari',
      divisionId: 'rangpur',
      nameEn: 'Nilphamari',
      nameBn: 'নীলফামারী',
      latitude: 25.9318,
      longitude: 88.8560,
    ),
    BdDistrict(
      id: 'panchagarh',
      divisionId: 'rangpur',
      nameEn: 'Panchagarh',
      nameBn: 'পঞ্চগড়',
      latitude: 26.3411,
      longitude: 88.5542,
    ),
    BdDistrict(
      id: 'rangpur',
      divisionId: 'rangpur',
      nameEn: 'Rangpur',
      nameBn: 'রংপুর',
      latitude: 25.7439,
      longitude: 89.2752,
    ),
    BdDistrict(
      id: 'thakurgaon',
      divisionId: 'rangpur',
      nameEn: 'Thakurgaon',
      nameBn: 'ঠাকুরগাঁও',
      latitude: 26.0337,
      longitude: 88.4617,
    ),

    // Mymensingh Division (4)
    BdDistrict(
      id: 'jamalpur',
      divisionId: 'mymensingh',
      nameEn: 'Jamalpur',
      nameBn: 'জামালপুর',
      latitude: 24.9375,
      longitude: 89.9378,
    ),
    BdDistrict(
      id: 'mymensingh',
      divisionId: 'mymensingh',
      nameEn: 'Mymensingh',
      nameBn: 'ময়মনসিংহ',
      latitude: 24.7471,
      longitude: 90.4203,
    ),
    BdDistrict(
      id: 'netrokona',
      divisionId: 'mymensingh',
      nameEn: 'Netrokona',
      nameBn: 'নেত্রকোণা',
      latitude: 24.8709,
      longitude: 90.7279,
    ),
    BdDistrict(
      id: 'sherpur',
      divisionId: 'mymensingh',
      nameEn: 'Sherpur',
      nameBn: 'শেরপুর',
      latitude: 25.0205,
      longitude: 90.0153,
    ),
  ];

  static BdDivision? divisionById(String? id) {
    if (id == null || id.isEmpty) return null;
    final lower = id.trim().toLowerCase();
    for (final d in divisions) {
      if (d.id == lower || d.nameEn.toLowerCase() == lower || d.nameBn == id) {
        return d;
      }
    }
    return null;
  }

  static List<BdDistrict> districtsForDivision(String? divisionId) {
    if (divisionId == null || divisionId.isEmpty) return districts;
    final lower = divisionId.trim().toLowerCase();
    return districts.where((d) => d.divisionId == lower).toList();
  }

  static BdDistrict? districtByIdOrName(String? value) {
    if (value == null || value.isEmpty) return null;
    final lower = value.trim().toLowerCase();
    for (final d in districts) {
      if (d.id == lower ||
          d.nameEn.toLowerCase() == lower ||
          d.nameBn == value.trim()) {
        return d;
      }
    }
    return null;
  }

  /// Fetches upazilas for a given district from the public BD API
  /// (`https://bdapis.com/api/v1.2/district/{name}`), caching the list locally.
  static Future<List<String>> fetchUpazilas(BdDistrict district) async {
    final cacheKey = '$_upazilaCachePrefix${district.id}';
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRaw = prefs.getString(cacheKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final decoded = jsonDecode(cachedRaw) as List<dynamic>;
        final cachedList = decoded.map((e) => e.toString()).toList();
        if (cachedList.isNotEmpty) return cachedList;
      }
    } catch (_) {}

    final apiName = district.nameEn.toLowerCase().replaceAll("'", '');
    final uri = Uri.https('bdapis.com', '/api/v1.2/district/$apiName');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        return const [];
      }
      final body = await res.transform(utf8.decoder).join();
      final root = jsonDecode(body) as Map<String, dynamic>;
      final list = parseUpazilasResponse(root);
      if (list.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(cacheKey, jsonEncode(list));
        } catch (_) {}
      }
      return list;
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  /// Parses the upazila array from the `bdapis.com/api/v1.2/district/...` payload.
  static List<String> parseUpazilasResponse(Map<String, dynamic> root) {
    final data = root['data'];
    if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is Map<String, dynamic>) {
        final upazilas = first['upazillas'] ?? first['upazilla'];
        if (upazilas is List) {
          return upazilas
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
    }
    return const [];
  }
}
