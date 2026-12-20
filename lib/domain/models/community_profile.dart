import 'dart:convert';

import 'employee_profile.dart';

/// Safe, non-financial public profile stored under `/public_profiles/{uid}`
/// for the Community & Colleagues directory. Never contains salary, loan, tax,
/// or leave balance fields.
class CommunityProfile {
  const CommunityProfile({
    required this.uid,
    required this.fullName,
    required this.designation,
    required this.organizationName,
    this.department = '',
    required this.organizationType,
    this.division = '',
    this.district = '',
    this.upazila = '',
    this.showPhone = false,
    this.phone = '',
    this.email = '',
    this.photoBase64,
    this.isVerified = false,
    this.updatedAt,
  });

  final String uid;
  final String fullName;
  final String designation;
  final String organizationName;
  final String department;
  final OrganizationType organizationType;
  final String division;
  final String district;
  final String upazila;
  final bool showPhone;
  final String phone;
  final String email;
  final String? photoBase64;
  final bool isVerified;
  final DateTime? updatedAt;

  /// Creates a safe public copy from the user's [EmployeeProfile].
  /// When [showPhone] is false, [phone] and [email] are stored as empty strings
  /// so private contact details are never exposed to Firestore readers.
  factory CommunityProfile.fromEmployeeProfile(
    EmployeeProfile p, {
    required bool showPhone,
  }) {
    return CommunityProfile(
      uid: p.id,
      fullName: p.fullName,
      designation: p.designation,
      organizationName: p.organizationName,
      department: p.department,
      organizationType: p.organizationType,
      division: p.division,
      district: p.district,
      upazila: p.upazila,
      showPhone: showPhone,
      phone: showPhone ? p.phone.trim() : '',
      email: showPhone ? p.email.trim() : '',
      photoBase64: p.photoBase64,
      isVerified: p.isEmailVerified,
      updatedAt: DateTime.now(),
    );
  }

  /// Computes a Facebook-style relevance score relative to the current user [me].
  int matchScore(EmployeeProfile me) {
    if (uid == me.id) return -1;
    var score = 0;
    final myOrg = me.organizationName.trim().toLowerCase();
    final theirOrg = organizationName.trim().toLowerCase();
    if (myOrg.isNotEmpty && myOrg == theirOrg) {
      score += 100;
    }
    final myDept = me.department.trim().toLowerCase();
    final theirDept = department.trim().toLowerCase();
    if (myDept.isNotEmpty && myDept == theirDept) {
      score += (myOrg.isNotEmpty && myOrg == theirOrg) ? 40 : 20;
    }
    final myUpazila = me.upazila.trim().toLowerCase();
    final theirUpazila = upazila.trim().toLowerCase();
    if (myUpazila.isNotEmpty && myUpazila == theirUpazila) {
      score += 50;
    }
    final myDistrict = me.district.trim().toLowerCase();
    final theirDistrict = district.trim().toLowerCase();
    if (myDistrict.isNotEmpty && myDistrict == theirDistrict) {
      score += 35;
    }
    final myDivision = me.division.trim().toLowerCase();
    final theirDivision = division.trim().toLowerCase();
    if (myDivision.isNotEmpty && myDivision == theirDivision) {
      score += 15;
    }
    if (organizationType == me.organizationType) {
      score += 10;
    }
    return score;
  }

  bool isSameOffice(EmployeeProfile me) {
    final myOrg = me.organizationName.trim().toLowerCase();
    final theirOrg = organizationName.trim().toLowerCase();
    return myOrg.isNotEmpty && myOrg == theirOrg;
  }

  bool isSameArea(EmployeeProfile me) {
    final myDist = me.district.trim().toLowerCase();
    final theirDist = district.trim().toLowerCase();
    if (myDist.isNotEmpty && myDist == theirDist) return true;
    final myDiv = me.division.trim().toLowerCase();
    final theirDiv = division.trim().toLowerCase();
    return myDiv.isNotEmpty && myDiv == theirDiv;
  }

  /// True if the member's public profile was active/synced within the last 15 minutes.
  bool get isRecentlyActive {
    if (updatedAt == null) return false;
    return DateTime.now().difference(updatedAt!).inMinutes.abs() <= 15;
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'fullName': fullName,
    'designation': designation,
    'organizationName': organizationName,
    'department': department,
    'organizationType': organizationType.name,
    'division': division,
    'district': district,
    'upazila': upazila,
    'showPhone': showPhone,
    'phone': showPhone ? phone : '',
    'email': showPhone ? email : '',
    'photoBase64': photoBase64,
    'isVerified': isVerified,
    'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
  };

  factory CommunityProfile.fromMap(Map<String, dynamic> map) {
    final orgName = map['organizationType'] as String? ?? 'government';
    final orgType = OrganizationType.values.firstWhere(
      (e) => e.name == orgName,
      orElse: () => OrganizationType.government,
    );
    final showPhone = map['showPhone'] as bool? ?? false;
    return CommunityProfile(
      uid: map['uid']?.toString() ?? '',
      fullName: map['fullName']?.toString() ?? '',
      designation: map['designation']?.toString() ?? '',
      organizationName: map['organizationName']?.toString() ?? '',
      department: map['department']?.toString() ?? '',
      organizationType: orgType,
      division: map['division']?.toString() ?? '',
      district: map['district']?.toString() ?? '',
      upazila: map['upazila']?.toString() ?? '',
      showPhone: showPhone,
      phone: showPhone ? (map['phone']?.toString() ?? '') : '',
      email: showPhone ? (map['email']?.toString() ?? '') : '',
      photoBase64: map['photoBase64'] as String?,
      isVerified: map['isVerified'] as bool? ?? false,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory CommunityProfile.fromJson(String source) =>
      CommunityProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
