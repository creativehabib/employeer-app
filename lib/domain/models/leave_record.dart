import 'dart:convert';

enum LeaveType {
  casual('Casual Leave (CL)', 'নৈমিত্তিক ছুটি (CL)'),
  earned('Earned Leave (EL)', 'অর্জিত ছুটি (EL)'),
  recreation('Recreation Leave', 'শ্রান্তি বিনোদন ছুটি');

  const LeaveType(this.labelEn, this.labelBn);
  final String labelEn;
  final String labelBn;
  String label(bool isBn) => isBn ? labelBn : labelEn;
}

class LeaveRecord {
  const LeaveRecord({
    required this.id,
    required this.type,
    required this.startDate,
    required this.days,
    required this.reason,
  });

  final String id;
  final LeaveType type;
  final DateTime startDate;
  final int days;
  final String reason;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'startDate': startDate.toIso8601String(),
        'days': days,
        'reason': reason,
      };

  factory LeaveRecord.fromMap(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? 'casual';
    final type = LeaveType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => LeaveType.casual,
    );
    return LeaveRecord(
      id: map['id'] as String,
      type: type,
      startDate: DateTime.parse(map['startDate'] as String),
      days: map['days'] as int,
      reason: map['reason'] as String? ?? '',
    );
  }

  String toJson() => jsonEncode(toMap());

  factory LeaveRecord.fromJson(String source) =>
      LeaveRecord.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
