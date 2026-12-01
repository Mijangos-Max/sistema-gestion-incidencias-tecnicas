import 'package:intl/intl.dart';

class DateFormatter {
  const DateFormatter._();

  static String formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'es').format(local);
    } on Object {
      return _fallbackDateTime(local);
    }
  }

  static String formatShortDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    try {
      return DateFormat('dd MMM yyyy', 'es').format(local);
    } on Object {
      final day = local.day.toString().padLeft(2, '0');
      final month = _spanishMonths[local.month - 1];
      return '$day $month ${local.year}';
    }
  }

  static String _fallbackDateTime(DateTime local) {
    final day = local.day.toString().padLeft(2, '0');
    final month = _spanishMonths[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day $month ${local.year}, $hour:$minute';
  }

  static const List<String> _spanishMonths = <String>[
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
}
