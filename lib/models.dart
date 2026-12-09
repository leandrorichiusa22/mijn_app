import 'package:flutter/material.dart';

import 'datum.dart';

/// De drie agenda's. "Alles" is geen aparte agenda maar toont deze drie samen.
enum Agenda {
  prive('Privé', Colors.green, Icons.person_outline),
  school('School', Colors.orange, Icons.school_outlined),
  werk('Werk', Colors.blue, Icons.work_outline);

  const Agenda(this.naam, this.kleur, this.icoon);

  final String naam;
  final Color kleur;
  final IconData icoon;
}

enum Herhaling {
  geen('Niet herhalen'),
  dagelijks('Elke dag'),
  werkdagen('Elke werkdag (ma–vr)'),
  wekelijks('Elke week'),
  tweewekelijks('Om de twee weken'),
  maandelijks('Elke maand'),
  jaarlijks('Elk jaar');

  const Herhaling(this.label);

  final String label;
}

/// Eén afspraak, eventueel herhalend.
///
/// Bij een afspraak voor de hele dag zijn [start] en [eind] middernacht van
/// respectievelijk de eerste en de laatste dag.
class Afspraak {
  Afspraak({
    required this.id,
    required this.titel,
    required this.agenda,
    required this.start,
    required this.eind,
    this.heleDag = false,
    this.locatie = '',
    this.notities = '',
    this.herhaling = Herhaling.geen,
    this.herhalingTot,
    Set<String>? uitzonderingen,
  }) : uitzonderingen = uitzonderingen ?? <String>{};

  final String id;
  final String titel;
  final Agenda agenda;
  final DateTime start;
  final DateTime eind;
  final bool heleDag;
  final String locatie;
  final String notities;
  final Herhaling herhaling;
  final DateTime? herhalingTot;

  /// Dagen (als [dagSleutel]) waarop één keer van een reeks is verwijderd.
  final Set<String> uitzonderingen;

  Duration get duur => eind.difference(start);

  /// Over hoeveel extra dagen de afspraak doorloopt (0 = één dag).
  int get spanDagen {
    final s = dagVan(start);
    var e = dagVan(eind);
    // Een afspraak die om precies middernacht eindigt, telt die dag niet mee.
    if (!heleDag && eind.isAfter(start) && eind == e && e.isAfter(s)) {
      e = DateTime(e.year, e.month, e.day - 1);
    }
    final d = dagVerschil(s, e);
    return d < 0 ? 0 : d;
  }

  /// Begint er op dag [c] een keer van deze afspraak?
  bool _isStartdag(DateTime c) {
    final s = dagVan(start);
    if (c.isBefore(s)) return false;
    final tot = herhalingTot;
    if (tot != null && c.isAfter(dagVan(tot))) return false;
    if (uitzonderingen.contains(dagSleutel(c))) return false;
    return switch (herhaling) {
      Herhaling.geen => c == s,
      Herhaling.dagelijks => true,
      Herhaling.werkdagen => c.weekday <= 5,
      Herhaling.wekelijks => c.weekday == s.weekday,
      Herhaling.tweewekelijks =>
        c.weekday == s.weekday && (dagVerschil(s, c) ~/ 7).isEven,
      Herhaling.maandelijks => c.day == s.day,
      Herhaling.jaarlijks => c.month == s.month && c.day == s.day,
    };
  }

  /// De keer van deze afspraak die op [dag] valt, of null.
  Voorval? voorvalOp(DateTime dag) {
    final d = dagVan(dag);
    for (var k = 0; k <= spanDagen; k++) {
      final c = DateTime(d.year, d.month, d.day - k);
      if (_isStartdag(c)) return maakVoorval(c);
    }
    return null;
  }

  /// Maakt de keer die op startdag [c] begint.
  Voorval maakVoorval(DateTime c) {
    if (heleDag) {
      return Voorval(
        afspraak: this,
        start: c,
        eind: DateTime(c.year, c.month, c.day + spanDagen),
        startdag: c,
      );
    }
    final s = DateTime(c.year, c.month, c.day, start.hour, start.minute);
    return Voorval(afspraak: this, start: s, eind: s.add(duur), startdag: c);
  }

  Voorval get eersteVoorval => maakVoorval(dagVan(start));

  Map<String, dynamic> naarJson() => {
        'id': id,
        'titel': titel,
        'agenda': agenda.name,
        'start': start.toIso8601String(),
        'eind': eind.toIso8601String(),
        'heleDag': heleDag,
        'locatie': locatie,
        'notities': notities,
        'herhaling': herhaling.name,
        'herhalingTot': herhalingTot?.toIso8601String(),
        'uitzonderingen': uitzonderingen.toList(),
      };

  factory Afspraak.vanJson(Map<String, dynamic> j) {
    final tot = j['herhalingTot'] as String?;
    return Afspraak(
      id: j['id'] as String,
      titel: j['titel'] as String? ?? '',
      agenda: Agenda.values.asNameMap()[j['agenda']] ?? Agenda.prive,
      start: DateTime.parse(j['start'] as String),
      eind: DateTime.parse(j['eind'] as String),
      heleDag: j['heleDag'] as bool? ?? false,
      locatie: j['locatie'] as String? ?? '',
      notities: j['notities'] as String? ?? '',
      herhaling:
          Herhaling.values.asNameMap()[j['herhaling']] ?? Herhaling.geen,
      herhalingTot: tot == null ? null : DateTime.parse(tot),
      uitzonderingen: {
        for (final u in (j['uitzonderingen'] as List<dynamic>? ?? const []))
          u as String,
      },
    );
  }
}

/// Eén concrete keer van een afspraak op de kalender.
class Voorval {
  const Voorval({
    required this.afspraak,
    required this.start,
    required this.eind,
    required this.startdag,
  });

  final Afspraak afspraak;
  final DateTime start;
  final DateTime eind;
  final DateTime startdag;

  String get tijdTekst {
    if (afspraak.heleDag) {
      return zelfdeDag(start, eind)
          ? 'Hele dag'
          : 'Hele dag · ${datumKort(start)} – ${datumKort(eind)}';
    }
    if (zelfdeDag(start, eind)) return '${tijd(start)} – ${tijd(eind)}';
    return '${datumKort(start)} ${tijd(start)} – ${datumKort(eind)} ${tijd(eind)}';
  }
}
