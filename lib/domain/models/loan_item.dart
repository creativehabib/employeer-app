import 'dart:convert';

class LoanItem {
  const LoanItem({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.monthlyInstallment,
    required this.totalInstallments,
    required this.paidInstallments,
    this.isActive = true,
  });

  final String id;
  final String title;
  final double totalAmount;
  final double monthlyInstallment;
  final int totalInstallments;
  final int paidInstallments;
  final bool isActive;

  int get remainingInstallments =>
      (totalInstallments - paidInstallments).clamp(0, totalInstallments);

  double get remainingAmount =>
      (remainingInstallments * monthlyInstallment).clamp(0, totalAmount);

  bool get isCompleted => remainingInstallments == 0;

  LoanItem copyWith({
    String? id,
    String? title,
    double? totalAmount,
    double? monthlyInstallment,
    int? totalInstallments,
    int? paidInstallments,
    bool? isActive,
  }) {
    return LoanItem(
      id: id ?? this.id,
      title: title ?? this.title,
      totalAmount: totalAmount ?? this.totalAmount,
      monthlyInstallment: monthlyInstallment ?? this.monthlyInstallment,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'totalAmount': totalAmount,
        'monthlyInstallment': monthlyInstallment,
        'totalInstallments': totalInstallments,
        'paidInstallments': paidInstallments,
        'isActive': isActive,
      };

  factory LoanItem.fromMap(Map<String, dynamic> map) {
    return LoanItem(
      id: map['id'] as String,
      title: map['title'] as String,
      totalAmount: (map['totalAmount'] as num).toDouble(),
      monthlyInstallment: (map['monthlyInstallment'] as num).toDouble(),
      totalInstallments: map['totalInstallments'] as int,
      paidInstallments: map['paidInstallments'] as int,
      isActive: map['isActive'] as bool? ?? true,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory LoanItem.fromJson(String source) =>
      LoanItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
