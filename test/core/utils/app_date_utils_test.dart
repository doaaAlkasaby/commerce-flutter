import 'package:flutter_test/flutter_test.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';

void main() {
  group('AppDateUtils Unit Tests', () {
    test('Formats ISO 8601 string to yyyy-MM-dd hh:mm a', () {
      const isoString = '2026-11-15T17:35:30.611Z';
      final resultEn = AppDateUtils.formatDate(
        isoString,
        format: 'yyyy-MM-dd hh:mm a',
        isArabic: false,
      );
      expect(resultEn, contains('2026-11-15'));
      expect(resultEn, matches(RegExp(r'\d{2}:\d{2}\s+(AM|PM)')));

      final resultAr = AppDateUtils.formatDate(
        isoString,
        format: 'yyyy-MM-dd hh:mm a',
        isArabic: true,
      );
      expect(resultAr, contains('2026-11-15'));
      expect(resultAr, matches(RegExp(r'\d{2}:\d{2}\s+(ص|م)')));
    });

    test('Formats ISO 8601 string to dd MMM yyyy hh:mm a', () {
      const isoString = '2026-11-15T17:35:30.611Z';
      final resultEn = AppDateUtils.formatDate(
        isoString,
        format: 'dd MMM yyyy hh:mm a',
        isArabic: false,
      );
      expect(resultEn, contains('Nov 2026'));

      final resultAr = AppDateUtils.formatDate(
        isoString,
        format: 'dd MMM yyyy hh:mm a',
        isArabic: true,
      );
      expect(resultAr, contains('نوفمبر 2026'));
    });

    test('Handles invalid or null inputs gracefully', () {
      expect(AppDateUtils.formatDate(null), equals(''));
      expect(AppDateUtils.formatDate('invalid-date'), equals('invalid-date'));
    });
  });
}
