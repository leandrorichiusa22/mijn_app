import 'package:flutter/material.dart';

import '../models.dart';
import '../opslag.dart';
import '../widgets/voorval_tegel.dart';
import 'afspraak_detail.dart';

class ZoekScherm extends StatefulWidget {
  const ZoekScherm({super.key, required this.opslag, required this.agendas});

  final AgendaOpslag opslag;
  final Set<Agenda> agendas;

  @override
  State<ZoekScherm> createState() => _ZoekSchermState();
}

class _ZoekSchermState extends State<ZoekScherm> {
  String _zoekterm = '';

  bool _past(Afspraak a, String q) =>
      a.titel.toLowerCase().contains(q) ||
      a.locatie.toLowerCase().contains(q) ||
      a.notities.toLowerCase().contains(q);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Zoek in titel, locatie of notities',
            border: InputBorder.none,
          ),
          onChanged: (w) => setState(() => _zoekterm = w),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.opslag,
        builder: (context, _) {
          final q = _zoekterm.trim().toLowerCase();
          if (q.isEmpty) {
            return const Center(child: Text('Typ om te zoeken'));
          }
          final resultaten = widget.opslag.afspraken
              .where((a) => widget.agendas.contains(a.agenda) && _past(a, q))
              .toList()
            ..sort((a, b) => b.start.compareTo(a.start));
          if (resultaten.isEmpty) {
            return const Center(child: Text('Niets gevonden'));
          }
          return ListView(
            children: [
              for (final a in resultaten)
                VoorvalTegel(
                  voorval: a.eersteVoorval,
                  toonAgenda: widget.agendas.length > 1,
                  toonDatum: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AfspraakDetailScherm(
                        opslag: widget.opslag,
                        voorval: a.eersteVoorval,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
