import 'dart:convert';

enum DeductionValueType {
  fixed('Fixed Amount', 'নির্দিষ্ট টাকা'),
  percentOfBasic('% of Basic', 'বেসিকের %');

  const DeductionValueType(this.labelEn, this.labelBn);
  final String labelEn;
  final String labelBn;
  String label(bool isBn) => isBn ? labelBn : labelEn;
}

class DeductionItem {
  const DeductionItem({
    required this.id,
    required this.title,
    required this.value,
    required this.valueType,
    this.isActive = true,
  });

  final String id;
  final String title;
  final double value;
  final DeductionValueType valueType;
  final bool isActive;

  double computeAmount(double basicSalary) {
    if (!isActive) return 0;
    return switch (valueType) {
      DeductionValueType.fixed => value,
      DeductionValueType.percentOfBasic => (basicSalary * value / 100.0),
    };
  }

  DeductionItem copyWith({
    String? id,
    String? title,
    double? value,
    DeductionValueType? valueType,
    bool? isActive,
  }) {
    return DeductionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      value: value ?? this.value,
      valueType: valueType ?? this.valueType,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'value': value,
        'valueType': valueType.name,
        'isActive': isActive,
      };

  factory DeductionItem.fromMap(Map<String, dynamic> map) {
    final typeName = map['valueType'] as String? ?? 'fixed';
    final valueType = DeductionValueType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => DeductionValueType.fixed,
    );
    return DeductionItem(
      id: map['id'] as String,
      title: map['title'] as String,
      value: (map['value'] as num).toDouble(),
      valueType: valueType,
      isActive: map['isActive'] as bool? ?? true,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory DeductionItem.fromJson(String source) =>
      DeductionItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
