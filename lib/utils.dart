const _days = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _months = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
];

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';

String fmtTime(DateTime d) => '${two(d.hour)}h${two(d.minute)}';

String fmtDateTime(DateTime d) => '${fmtDate(d)} · ${fmtTime(d)}';

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  return parts.first[0].toUpperCase();
}
