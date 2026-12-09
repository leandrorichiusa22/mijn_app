import 'package:flutter/material.dart';

import '../datum.dart';
import '../models.dart';
import '../opslag.dart';
import 'afspraak_bewerken.dart';

class AfspraakDetailScherm extends StatelessWidget {
  const AfspraakDetailScherm({
    super.key,
    required this.opslag,
    required this.voorval,
  });

  final AgendaOpslag opslag;
  final Voorval voorval;

  Future<void> _bewerk(BuildContext context) async {
    final navigator = Navigator.of(context);
    final opgeslagen = await navigator.push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AfspraakBewerkenScherm(
          opslag: opslag,
          bestaand: voorval.afspraak,
        ),
      ),
    );
    if (opgeslagen == true) navigator.pop();
  }

  Future<void> _verwijder(BuildContext context) async {
    final navigator = Navigator.of(context);
    final a = voorval.afspraak;
    final herhalend = a.herhaling != Herhaling.geen;

    final keuze = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Afspraak verwijderen?'),
        content: Text(
          herhalend
              ? '"${a.titel}" is een herhalende afspraak. Wat wil je verwijderen?'
              : '"${a.titel}" wordt verwijderd.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Annuleren'),
          ),
          if (herhalend)
            TextButton(
              onPressed: () => Navigator.pop(c, 'deze'),
              child: const Text('Alleen deze'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(c, 'alle'),
            child: Text(herhalend ? 'Hele reeks' : 'Verwijderen'),
          ),
        ],
      ),
    );

    if (keuze == 'deze') {
      opslag.verwijderVoorval(voorval);
    } else if (keuze == 'alle') {
      opslag.verwijderen(a);
    } else {
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final a = voorval.afspraak;
    final tekst = Theme.of(context).textTheme;

    var herhaalTekst = a.herhaling.label;
    final tot = a.herhalingTot;
    if (tot != null) herhaalTekst += ', tot ${datumKort(tot)} ${tot.year}';

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Bewerken',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _bewerk(context),
          ),
          IconButton(
            tooltip: 'Verwijderen',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _verwijder(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: a.agenda.kleur,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(a.titel, style: tekst.headlineSmall)),
            ],
          ),
          const SizedBox(height: 16),
          _Rij(icoon: a.agenda.icoon, tekst: a.agenda.naam),
          _Rij(
            icoon: Icons.schedule,
            tekst:
                '${hoofdletter(datumLang(voorval.start))}\n${voorval.tijdTekst}',
          ),
          if (a.herhaling != Herhaling.geen)
            _Rij(icoon: Icons.repeat, tekst: herhaalTekst),
          if (a.locatie.isNotEmpty)
            _Rij(icoon: Icons.place_outlined, tekst: a.locatie),
          if (a.notities.isNotEmpty)
            _Rij(icoon: Icons.notes, tekst: a.notities),
        ],
      ),
    );
  }
}

class _Rij extends StatelessWidget {
  const _Rij({required this.icoon, required this.tekst});

  final IconData icoon;
  final String tekst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icoon, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: SelectableText(
              tekst,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
