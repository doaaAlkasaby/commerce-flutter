class AppDateUtils {
  static const List<String> _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Parses an ISO 8601 date string, [DateTime], or timestamp into a local [DateTime].
  static DateTime? parseDate(dynamic input) {
    if (input == null) return null;
    if (input is DateTime) return input.toLocal();
    if (input is int) {
      return DateTime.fromMillisecondsSinceEpoch(input).toLocal();
    }
    if (input is String && input.trim().isNotEmpty) {
      try {
        return DateTime.parse(input.trim()).toLocal();
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Formats date string, [DateTime], or timestamp into custom patterns.
  ///
  /// Supported tokens:
  /// - `yyyy`: 4-digit year (e.g. 2026)
  /// - `MMM`: Month abbreviation/name (e.g. Nov or نوفمبر)
  /// - `MM`: 2-digit month number (e.g. 11)
  /// - `dd`: 2-digit day of month (e.g. 15)
  /// - `d`: Day of month (e.g. 15)
  /// - `HH`: 24-hour hour (e.g. 17)
  /// - `hh`: 12-hour hour (e.g. 05)
  /// - `mm`: 2-digit minute (e.g. 35)
  /// - `a`: AM/PM indicator (e.g. PM or م)
  static String formatDate(
    dynamic input, {
    String format = 'dd MMM yyyy hh:mm a',
    bool isArabic = false,
  }) {
    final dateTime = parseDate(input);
    if (dateTime == null) {
      return input?.toString() ?? '';
    }

    final year = dateTime.year.toString().padLeft(4, '0');
    final monthNumber = dateTime.month.toString().padLeft(2, '0');
    final monthName = isArabic
        ? _monthsAr[dateTime.month - 1]
        : _monthsEn[dateTime.month - 1];
    final day = dateTime.day.toString().padLeft(2, '0');
    final daySingle = dateTime.day.toString();

    final hour24 = dateTime.hour.toString().padLeft(2, '0');
    int hour12Val = dateTime.hour % 12;
    if (hour12Val == 0) hour12Val = 12;
    final hour12 = hour12Val.toString().padLeft(2, '0');

    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12
        ? (isArabic ? 'م' : 'PM')
        : (isArabic ? 'ص' : 'AM');

    String result = format;
    result = result.replaceAll('yyyy', year);
    result = result.replaceAll('MMM', monthName);
    result = result.replaceAll('MM', monthNumber);
    result = result.replaceAll('dd', day);
    result = result.replaceAll('d', daySingle);
    result = result.replaceAll('HH', hour24);
    result = result.replaceAll('hh', hour12);
    result = result.replaceAll('mm', minute);
    result = result.replaceAll('a', period);

    return result;
  }

  /// Preset: `yyyy-MM-dd hh:mm a` (e.g. "2026-11-15 05:35 PM")
  static String formatNumericWithTime(dynamic input, {bool isArabic = false}) {
    return formatDate(input, format: 'yyyy-MM-dd hh:mm a', isArabic: isArabic);
  }

  /// Preset: `dd MMM yyyy hh:mm a` (e.g. "15 Nov 2026 05:35 PM")
  static String formatNamedWithTime(dynamic input, {bool isArabic = false}) {
    return formatDate(input, format: 'dd MMM yyyy hh:mm a', isArabic: isArabic);
  }

  /// Preset: `dd MMM yyyy` (e.g. "15 Nov 2026")
  static String formatNamedDate(dynamic input, {bool isArabic = false}) {
    return formatDate(input, format: 'dd MMM yyyy', isArabic: isArabic);
  }
}
