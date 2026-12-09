import 'package:intl/intl.dart';

String formatDuration(Duration d, {bool forceHours = false}) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return (h > 0 || forceHours) ? '$h:$m:$s' : '$m:$s';
}

String formatMs(int ms) => formatDuration(Duration(milliseconds: ms));

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
}

String formatDate(DateTime d, String locale) =>
    DateFormat.yMMMd(locale).format(d);
String formatDateTime(DateTime d, String locale) =>
    DateFormat.yMMMd(locale).add_Hm().format(d);
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Nombre de archivo seguro y descriptivo:
/// "Acta_Reunion_Proyecto_2026-12-09".
String safeFileName(String input, {int maxLength = 80}) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñçÁÀÄÂÃÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑÇ';
  const to = 'aaaaaeeeeiiiiooooouuuuncAAAAAEEEEIIIIOOOOOUUUUNC';
  final sb = StringBuffer();
  for (final r in input.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    sb.write(i >= 0 ? to[i] : ch);
  }
  var s = sb
      .toString()
      .replaceAll(RegExp(r'[^A-Za-z0-9\-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  if (s.isEmpty) s = 'Notelia';
  return s.length > maxLength ? s.substring(0, maxLength) : s;
}
