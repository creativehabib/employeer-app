import 'dart:convert';
import '../../data/services/bd_payscale_data.dart';

enum OrganizationType {
  government('Government', 'সরকারি'),
  autonomous('Autonomous', 'স্বায়ত্তশাসিত'),
  private('Private', 'বেসরকারি');

  const OrganizationType(this.labelEn, this.labelBn);
  final String labelEn;
  final String labelBn;
  String label(bool isBn) => isBn ? labelBn : labelEn;
}

enum UserRole {
  employee('Employee', 'চাকরিজীবী'),
  admin('Admin', 'অ্যাডমিন');

  const UserRole(this.labelEn, this.labelBn);
  final String labelEn;
  final String labelBn;
  String label(bool isBn) => isBn ? labelBn : labelEn;
}

class EmployeeProfile {
  const EmployeeProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone = '',
    required this.designation,
    required this.organizationName,
    this.department = '',
    required this.organizationType,
    required this.dateOfBirth,
    required this.joiningDate,
    this.role = UserRole.employee,
    this.isEmailVerified = false,
    this.isActive = true,
    this.lastRecreationLeaveDate,
    this.retirementAge = 59,
    this.payGrade = 9,
    required this.basicSalary,
    this.pre2026Basic,
    this.postingArea = PostingArea.dhakaCity,
    this.division = '',
    this.district = '',
    this.upazila = '',
    this.childrenCount = 0,
    this.houseRentPercent = 55.0,
    this.medicalAllowance = 1500.0,
    this.otherAllowance = 0.0,
    this.customIncrementRate = 5.0,
    this.salaryDayOfMonth = 1,
    this.casualLeaveLimit = 20,
    this.earnedLeaveBalanceDays = 0,
    this.autoIncomeTax = true,
    this.photoBase64,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String designation;
  final String organizationName;
  final String department;
  final OrganizationType organizationType;
  final DateTime dateOfBirth;
  final DateTime joiningDate;
  final UserRole role;
  final bool isEmailVerified;
  final bool isActive;
  final DateTime? lastRecreationLeaveDate;
  final int retirementAge;

  /// Pay grade (1-20 for Bangladesh National Pay Scale, 0 for custom/private).
  final int payGrade;
  final double basicSalary;
  final double? pre2026Basic;
  final PostingArea postingArea;
  final String division;
  final String district;
  final String upazila;
  final int childrenCount;
  final double houseRentPercent;
  final double medicalAllowance;
  final double otherAllowance;
  final double customIncrementRate;
  final int salaryDayOfMonth;
  final int casualLeaveLimit;
  final int earnedLeaveBalanceDays;
  final bool autoIncomeTax;
  final String? photoBase64;
  final DateTime? createdAt;

  bool get isAdmin => role == UserRole.admin;

  EmployeeProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? designation,
    String? organizationName,
    String? department,
    OrganizationType? organizationType,
    DateTime? dateOfBirth,
    DateTime? joiningDate,
    UserRole? role,
    bool? isEmailVerified,
    bool? isActive,
    DateTime? lastRecreationLeaveDate,
    bool clearLastRecreationLeaveDate = false,
    int? retirementAge,
    int? payGrade,
    double? basicSalary,
    double? pre2026Basic,
    bool clearPre2026Basic = false,
    PostingArea? postingArea,
    String? division,
    String? district,
    String? upazila,
    int? childrenCount,
    double? houseRentPercent,
    double? medicalAllowance,
    double? otherAllowance,
    double? customIncrementRate,
    int? salaryDayOfMonth,
    int? casualLeaveLimit,
    int? earnedLeaveBalanceDays,
    bool? autoIncomeTax,
    String? photoBase64,
    bool clearPhotoBase64 = false,
    DateTime? createdAt,
  }) {
    return EmployeeProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      designation: designation ?? this.designation,
      organizationName: organizationName ?? this.organizationName,
      department: department ?? this.department,
      organizationType: organizationType ?? this.organizationType,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      joiningDate: joiningDate ?? this.joiningDate,
      role: role ?? this.role,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isActive: isActive ?? this.isActive,
      lastRecreationLeaveDate: clearLastRecreationLeaveDate
          ? null
          : (lastRecreationLeaveDate ?? this.lastRecreationLeaveDate),
      retirementAge: retirementAge ?? this.retirementAge,
      payGrade: payGrade ?? this.payGrade,
      basicSalary: basicSalary ?? this.basicSalary,
      pre2026Basic: clearPre2026Basic
          ? null
          : (pre2026Basic ?? this.pre2026Basic),
      postingArea: postingArea ?? this.postingArea,
      division: division ?? this.division,
      district: district ?? this.district,
      upazila: upazila ?? this.upazila,
      childrenCount: childrenCount ?? this.childrenCount,
      houseRentPercent: houseRentPercent ?? this.houseRentPercent,
      medicalAllowance: medicalAllowance ?? this.medicalAllowance,
      otherAllowance: otherAllowance ?? this.otherAllowance,
      customIncrementRate: customIncrementRate ?? this.customIncrementRate,
      salaryDayOfMonth: salaryDayOfMonth ?? this.salaryDayOfMonth,
      casualLeaveLimit: casualLeaveLimit ?? this.casualLeaveLimit,
      earnedLeaveBalanceDays:
          earnedLeaveBalanceDays ?? this.earnedLeaveBalanceDays,
      autoIncomeTax: autoIncomeTax ?? this.autoIncomeTax,
      photoBase64: clearPhotoBase64 ? null : (photoBase64 ?? this.photoBase64),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'designation': designation,
    'organizationName': organizationName,
    'department': department,
    'organizationType': organizationType.name,
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'joiningDate': joiningDate.toIso8601String(),
    'role': role.name,
    'isEmailVerified': isEmailVerified,
    'isActive': isActive,
    'lastRecreationLeaveDate': lastRecreationLeaveDate?.toIso8601String(),
    'retirementAge': retirementAge,
    'payGrade': payGrade,
    'basicSalary': basicSalary,
    'pre2026Basic': pre2026Basic,
    'postingArea': postingArea.name,
    'division': division,
    'district': district,
    'upazila': upazila,
    'childrenCount': childrenCount,
    'houseRentPercent': houseRentPercent,
    'medicalAllowance': medicalAllowance,
    'otherAllowance': otherAllowance,
    'customIncrementRate': customIncrementRate,
    'salaryDayOfMonth': salaryDayOfMonth,
    'casualLeaveLimit': casualLeaveLimit,
    'earnedLeaveBalanceDays': earnedLeaveBalanceDays,
    'autoIncomeTax': autoIncomeTax,
    'photoBase64': photoBase64,
    'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  factory EmployeeProfile.fromMap(Map<String, dynamic> map) {
    final orgName = map['organizationType'] as String? ?? 'government';
    final orgType = OrganizationType.values.firstWhere(
      (e) => e.name == orgName,
      orElse: () => OrganizationType.government,
    );
    final roleName = map['role'] as String? ?? 'employee';
    final role = UserRole.values.firstWhere(
      (e) => e.name == roleName,
      orElse: () => UserRole.employee,
    );
    final areaName = map['postingArea'] as String? ?? 'otherCity';
    final postingArea = PostingArea.values.firstWhere(
      (e) => e.name == areaName,
      orElse: () => PostingArea.otherCity,
    );
    return EmployeeProfile(
      id: map['id'] as String? ?? 'emp_1',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? (map['emailOrPhone'] as String? ?? ''),
      phone: map['phone'] as String? ?? '',
      designation: map['designation'] as String? ?? '',
      organizationName: map['organizationName'] as String? ?? '',
      department: map['department'] as String? ?? '',
      organizationType: orgType,
      dateOfBirth: DateTime.parse(map['dateOfBirth'] as String),
      joiningDate: DateTime.parse(map['joiningDate'] as String),
      role: role,
      isEmailVerified: map['isEmailVerified'] as bool? ?? false,
      isActive: map['isActive'] as bool? ?? true,
      lastRecreationLeaveDate: map['lastRecreationLeaveDate'] != null
          ? DateTime.parse(map['lastRecreationLeaveDate'] as String)
          : null,
      retirementAge: map['retirementAge'] as int? ?? 59,
      payGrade: map['payGrade'] as int? ?? 9,
      basicSalary: (map['basicSalary'] as num?)?.toDouble() ?? 22000.0,
      pre2026Basic: (map['pre2026Basic'] as num?)?.toDouble(),
      postingArea: postingArea,
      division: map['division'] as String? ?? '',
      district: map['district'] as String? ?? '',
      upazila: map['upazila'] as String? ?? '',
      childrenCount: map['childrenCount'] as int? ?? 0,
      houseRentPercent: (map['houseRentPercent'] as num?)?.toDouble() ?? 45.0,
      medicalAllowance: (map['medicalAllowance'] as num?)?.toDouble() ?? 1500.0,
      otherAllowance: (map['otherAllowance'] as num?)?.toDouble() ?? 0.0,
      customIncrementRate:
          (map['customIncrementRate'] as num?)?.toDouble() ?? 5.0,
      salaryDayOfMonth: map['salaryDayOfMonth'] as int? ?? 1,
      casualLeaveLimit: map['casualLeaveLimit'] as int? ?? 20,
      earnedLeaveBalanceDays: map['earnedLeaveBalanceDays'] as int? ?? 0,
      autoIncomeTax: map['autoIncomeTax'] as bool? ?? true,
      photoBase64: map['photoBase64'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory EmployeeProfile.fromJson(String source) =>
      EmployeeProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
