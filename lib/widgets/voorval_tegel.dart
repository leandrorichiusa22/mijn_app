import 'package:flutter/material.dart';

import '../datum.dart';
import '../models.dart';

/// Eén regel in een lijst met afspraken.
class VoorvalTegel extends StatelessWidget {
  const VoorvalTegel({
    super.key,
    required this.voorval,
    required this.toonAgenda,
    required this.onTap,
    this.toonDatum = false,
  });

  final Voorval voorval;
  final bool toonAgenda;
  final bool toonDatum;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = voorval.afspraak;
    final regels = <String>[
      if (toonDatum) '${datumKort(voorval.start)} ${voorval.start.year}',
      voorval.tijdTekst,
      if (a.locatie.isNotEmpty) a.locatie,
    ];

    Widget? achteraan;
    if (toonAgenda) {
      achteraan = Text(
        a.agenda.naam,
        style: TextStyle(color: a.agenda.kleur, fontSize: 12),
      );
    } else if (a.herhaling != Herhaling.geen) {
      achteraan = const Icon(Icons.repeat, size: 18);
    }

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 6,
        height: 40,
        decoration: BoxDecoration(
          color: a.agenda.kleur,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      title: Text(a.titel),
      subtitle: Text(regels.join(' · ')),
      trailing: achteraan,
    );
  }
}
