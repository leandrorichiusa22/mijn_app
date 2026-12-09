import 'package:flutter/material.dart';

import '../datum.dart';
import '../models.dart';
import '../opslag.dart';
import '../widgets/voorval_tegel.dart';
import 'afspraak_bewerken.dart';
import 'afspraak_detail.dart';
import 'zoeken.dart';

enum Weergave { maand, week, lijst }

/// Kalender voor één agenda, of voor alle agenda's samen.
class AgendaScherm extends StatefulWidget {
  const AgendaScherm({
    super.key,
    required this.opslag,
    required this.titel,
    required this.agendas,
    this.standaardAgenda,
  });

  final AgendaOpslag opslag;
  final String titel;
  final Set<Agenda> agendas;

  /// Agenda die voorgeselecteerd is bij een nieuwe afspraak.
  final Agenda? standaardAgenda;

  @override
  State<AgendaScherm> createState() => _AgendaSchermState();
}

class _AgendaSchermState extends State<AgendaScherm> {
  Weergave _weergave = Weergave.maand;
  DateTime _gekozen = dagVan(DateTime.now());
  late DateTime _maand = DateTime(_gekozen.year, _gekozen.month);

  bool get _toonAgenda => widget.agendas.length > 1;

  void _kies(DateTime dag) {
    setState(() {
      _gekozen = dagVan(dag);
      _maand = DateTime(dag.year, dag.month);
    });
  }

  void _verschuifMaand(int delta) {
    setState(() => _maand = DateTime(_maand.year, _maand.month + delta));
  }

  void _verschuifWeek(int delta) {
    _kies(DateTime(_gekozen.year, _gekozen.month, _gekozen.day + 7 * delta));
  }

  void _nieuw() {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => AfspraakBewerkenScherm(
          opslag: widget.opslag,
          standaardAgenda: widget.standaardAgenda ?? Agenda.prive,
          standaardDag: _gekozen,
        ),
      ),
    );
  }

  void _open(Voorval v) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AfspraakDetailScherm(opslag: widget.opslag, voorval: v),
      ),
    );
  }

  void _zoek() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ZoekScherm(opslag: widget.opslag, agendas: widget.agendas),
      ),
    );
  }

  void _veeg(DragEndDetails d, void Function(int) verschuif) {
    final v = d.primaryVelocity ?? 0;
    if (v < -200) verschuif(1);
    if (v > 200) verschuif(-1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titel),
        actions: [
          IconButton(
            tooltip: 'Vandaag',
            icon: const Icon(Icons.today),
            onPressed: () => _kies(DateTime.now()),
          ),
          IconButton(
            tooltip: 'Zoeken',
            icon: const Icon(Icons.search),
            onPressed: _zoek,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<Weergave>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: Weergave.maand, label: Text('Maand')),
                  ButtonSegment(value: Weergave.week, label: Text('Week')),
                  ButtonSegment(value: Weergave.lijst, label: Text('Lijst')),
                ],
                selected: {_weergave},
                onSelectionChanged: (s) => setState(() => _weergave = s.first),
              ),
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.opslag,
        builder: (context, _) {
          if (!widget.opslag.geladen) {
            return const Center(child: CircularProgressIndicator());
          }
          return switch (_weergave) {
            Weergave.maand => _maandWeergave(),
            Weergave.week => _weekWeergave(),
            Weergave.lijst => _lijstWeergave(),
          };
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nieuwe afspraak',
        onPressed: _nieuw,
        child: const Icon(Icons.add),
      ),
    );
  }

  // ---------- Maand ----------

  Widget _maandWeergave() {
    final eerste = _maand;
    final verschuiving = eerste.weekday - 1; // week begint op maandag
    final dagenInMaand = DateTime(eerste.year, eerste.month + 1, 0).day;
    final rijen = ((verschuiving + dagenInMaand) / 7).ceil();
    final begin = DateTime(eerste.year, eerste.month, 1 - verschuiving);
    final vandaag = dagVan(DateTime.now());
    final stijl = Theme.of(context).textTheme.labelSmall;

    return Column(
      children: [
        _Kop(
          tekst: '${hoofdletter(maandNamen[_maand.month - 1])} ${_maand.year}',
          vorige: () => _verschuifMaand(-1),
          volgende: () => _verschuifMaand(1),
        ),
        Row(
          children: [
            for (final d in dagenKort)
              Expanded(child: Center(child: Text(d, style: stijl))),
          ],
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onHorizontalDragEnd: (d) => _veeg(d, _verschuifMaand),
          child: Column(
            children: [
              for (var w = 0; w < rijen; w++)
                Row(
                  children: [
                    for (var k = 0; k < 7; k++)
                      Expanded(
                        child: _dagCel(
                          DateTime(begin.year, begin.month,
                              begin.day + w * 7 + k),
                          vandaag,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _dagLijst(_gekozen)),
      ],
    );
  }

  Widget _dagCel(DateTime dag, DateTime vandaag) {
    final kleuren = Theme.of(context).colorScheme;
    final inMaand = dag.month == _maand.month;
    final gekozen = dag == _gekozen;
    final isVandaag = dag == vandaag;
    final agendas = <Agenda>{
      for (final v in widget.opslag.voorvallenOp(dag, widget.agendas))
        v.afspraak.agenda,
    };

    Color? tekstKleur;
    if (gekozen) {
      tekstKleur = kleuren.onPrimary;
    } else if (!inMaand) {
      tekstKleur = kleuren.outline;
    }

    return InkWell(
      onTap: () => _kies(dag),
      child: SizedBox(
        height: 50,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gekozen ? kleuren.primary : null,
                border: isVandaag && !gekozen
                    ? Border.all(color: kleuren.primary, width: 1.5)
                    : null,
              ),
              child: Text(
                '${dag.day}',
                style: TextStyle(
                  color: tekstKleur,
                  fontWeight: isVandaag ? FontWeight.bold : null,
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final a in Agenda.values)
                    if (agendas.contains(a))
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: a.kleur,
                          shape: BoxShape.circle,
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dagLijst(DateTime dag) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: _dagSectie(dag, dagVan(DateTime.now()), toonLeeg: true),
    );
  }

  // ---------- Week ----------

  Widget _weekWeergave() {
    final maandag = DateTime(
        _gekozen.year, _gekozen.month, _gekozen.day - (_gekozen.weekday - 1));
    final zondag = DateTime(maandag.year, maandag.month, maandag.day + 6);
    final vandaag = dagVan(DateTime.now());

    return Column(
      children: [
        _Kop(
          tekst: '${datumKort(maandag)} – ${datumKort(zondag)} ${zondag.year}',
          vorige: () => _verschuifWeek(-1),
          volgende: () => _verschuifWeek(1),
        ),
        const Divider(height: 1),
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (d) => _veeg(d, _verschuifWeek),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (var i = 0; i < 7; i++)
                  ..._dagSectie(
                    DateTime(maandag.year, maandag.month, maandag.day + i),
                    vandaag,
                    toonLeeg: true,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Lijst ----------

  Widget _lijstWeergave() {
    final vandaag = dagVan(DateTime.now());
    final kinderen = <Widget>[];
    for (var i = 0; i < 365; i++) {
      final dag = DateTime(vandaag.year, vandaag.month, vandaag.day + i);
      kinderen.addAll(_dagSectie(dag, vandaag, toonLeeg: false));
    }
    if (kinderen.isEmpty) {
      return const Center(child: Text('Geen afspraken in het komende jaar'));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: kinderen,
    );
  }

  // ---------- Gedeeld ----------

  List<Widget> _dagSectie(DateTime dag, DateTime vandaag,
      {required bool toonLeeg}) {
    final voorvallen = widget.opslag.voorvallenOp(dag, widget.agendas);
    if (voorvallen.isEmpty && !toonLeeg) return const [];

    final thema = Theme.of(context);
    final isVandaag = dag == vandaag;
    return [
      InkWell(
        onTap: () => _kies(dag),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(
            hoofdletter(datumLang(dag)) + (isVandaag ? ' · vandaag' : ''),
            style: thema.textTheme.titleSmall?.copyWith(
              color: isVandaag ? thema.colorScheme.primary : null,
            ),
          ),
        ),
      ),
      if (voorvallen.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'Geen afspraken',
            style: thema.textTheme.bodySmall
                ?.copyWith(color: thema.colorScheme.outline),
          ),
        ),
      for (final v in voorvallen)
        VoorvalTegel(
          voorval: v,
          toonAgenda: _toonAgenda,
          onTap: () => _open(v),
        ),
    ];
  }
}

class _Kop extends StatelessWidget {
  const _Kop({
    required this.tekst,
    required this.vorige,
    required this.volgende,
  });

  final String tekst;
  final VoidCallback vorige;
  final VoidCallback volgende;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Vorige',
            icon: const Icon(Icons.chevron_left),
            onPressed: vorige,
          ),
          Expanded(
            child: Center(
              child: Text(tekst, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          IconButton(
            tooltip: 'Volgende',
            icon: const Icon(Icons.chevron_right),
            onPressed: volgende,
          ),
        ],
      ),
    );
  }
}
