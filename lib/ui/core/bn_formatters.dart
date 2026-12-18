import 'package:intl/intl.dart';
import '../../domain/use_cases/service_calculator.dart';

class BnFormatters {
  static const List<String> _bnDigits = [
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  static const List<String> _bnMonths = [
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];

  static String toBanglaDigits(String input) {
    final buffer = StringBuffer();
    for (final code in input.runes) {
      if (code >= 48 && code <= 57) {
        buffer.write(_bnDigits[code - 48]);
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }

  static String number(num value, {bool isBn = true}) {
    final raw = value is double && value % 1 == 0
        ? value.toInt().toString()
        : value.toString();
    return isBn ? toBanglaDigits(raw) : raw;
  }

  static String digits(String input, {bool isBn = true}) =>
      isBn ? toBanglaDigits(input) : input;

  static String taka(num amount, {bool isBn = true}) {
    final formatted = NumberFormat('#,##0', 'en_US').format(amount.round());
    return isBn ? '৳${toBanglaDigits(formatted)}' : '৳$formatted';
  }

  static String takaExact(num amount, {bool isBn = true}) {
    final roundedCents = (amount * 100).round();
    final hasCents = roundedCents % 100 != 0;
    final formatted = NumberFormat(
      hasCents ? '#,##0.00' : '#,##0',
      'en_US',
    ).format(roundedCents / 100.0);
    return isBn ? '৳${toBanglaDigits(formatted)}' : '৳$formatted';
  }

  static String date(DateTime d, {bool isBn = true}) {
    if (!isBn) {
      return DateFormat('dd MMM, yyyy').format(d);
    }
    final month = _bnMonths[d.month - 1];
    return '${toBanglaDigits(d.day.toString())} $month, ${toBanglaDigits(d.year.toString())}';
  }

  static String monthYear(DateTime d, {bool isBn = true}) {
    if (!isBn) {
      return DateFormat('MMMM yyyy').format(d);
    }
    final month = _bnMonths[d.month - 1];
    return '$month ${toBanglaDigits(d.year.toString())}';
  }

  static String duration(DateDurationBreakdown d, {bool isBn = true}) {
    if (!isBn) {
      return '${d.years} yrs ${d.months} mos ${d.days} days';
    }
    return '${toBanglaDigits(d.years.toString())} বছর '
        '${toBanglaDigits(d.months.toString())} মাস '
        '${toBanglaDigits(d.days.toString())} দিন';
  }
}
