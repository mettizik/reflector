const List<String> _months = [
  'січня', 'лютого', 'березня', 'квітня', 'травня', 'червня',
  'липня', 'серпня', 'вересня', 'жовтня', 'листопада', 'грудня',
];

const List<String> _shortMonths = [
  'січ', 'лют', 'бер', 'кві', 'тра', 'чер',
  'лип', 'сер', 'вер', 'жов', 'лис', 'гру',
];

/// «28 жов».
String shortDate(DateTime d) => '${d.day} ${_shortMonths[d.month - 1]}';

String two(int n) => n.toString().padLeft(2, '0');

String hm(int hour, int minute) => '${two(hour)}:${two(minute)}';

String minutesToHm(int minutes) => hm(minutes ~/ 60, minutes % 60);

/// «сьогодні, 14:05», «вчора, 09:30», «28 жовтня, 21:10».
String formatWhen(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime.utc(n.year, n.month, n.day);
  final day = DateTime.utc(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final time = hm(d.hour, d.minute);
  if (diff == 0) return 'сьогодні, $time';
  if (diff == 1) return 'вчора, $time';
  return '${d.day} ${_months[d.month - 1]}, $time';
}

/// «22 листопада».
String formatDay(DateTime d) => '${d.day} ${_months[d.month - 1]}';
