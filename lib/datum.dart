/// Hulpfuncties voor datums en Nederlandse weergave.

const maandNamen = [
  'januari', 'februari', 'maart', 'april', 'mei', 'juni',
  'juli', 'augustus', 'september', 'oktober', 'november', 'december',
];

const dagenKort = ['ma', 'di', 'wo', 'do', 'vr', 'za', 'zo'];

const dagenLang = [
  'maandag', 'dinsdag', 'woensdag', 'donderdag', 'vrijdag', 'zaterdag', 'zondag',
];

/// De datum zonder tijd (middernacht, lokale tijd).
DateTime dagVan(DateTime d) => DateTime(d.year, d.month, d.day);

/// Aantal kalenderdagen van [a] naar [b] (zomertijd-veilig).
int dagVerschil(DateTime a, DateTime b) {
  return DateTime.utc(b.year, b.month, b.day)
      .difference(DateTime.utc(a.year, a.month, a.day))
      .inDays;
}

bool zelfdeDag(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _tweeCijfers(int n) => n.toString().padLeft(2, '0');

/// Unieke sleutel per dag, bv. "2026-12-09".
String dagSleutel(DateTime d) =>
    '${d.year}-${_tweeCijfers(d.month)}-${_tweeCijfers(d.day)}';

String tijd(DateTime d) => '${_tweeCijfers(d.hour)}:${_tweeCijfers(d.minute)}';

/// bv. "woensdag 9 december 2026"
String datumLang(DateTime d) =>
    '${dagenLang[d.weekday - 1]} ${d.day} ${maandNamen[d.month - 1]} ${d.year}';

/// bv. "wo 9 dec"
String datumKort(DateTime d) =>
    '${dagenKort[d.weekday - 1]} ${d.day} ${maandNamen[d.month - 1].substring(0, 3)}';

String hoofdletter(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
