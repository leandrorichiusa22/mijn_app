import 'package:flutter/material.dart';

import '../datum.dart';
import '../models.dart';
import '../opslag.dart';

/// Nieuwe afspraak maken of een bestaande bewerken.
/// Geeft `true` terug bij het opslaan.
class AfspraakBewerkenScherm extends StatefulWidget {
  const AfspraakBewerkenScherm({
    super.key,
    required this.opslag,
    this.bestaand,
    this.standaardAgenda = Agenda.prive,
    this.standaardDag,
  });

  final AgendaOpslag opslag;
  final Afspraak? bestaand;
  final Agenda standaardAgenda;
  final DateTime? standaardDag;

  @override
  State<AfspraakBewerkenScherm> createState() => _AfspraakBewerkenSchermState();
}

class _AfspraakBewerkenSchermState extends State<AfspraakBewerkenScherm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titel;
  late final TextEditingController _locatie;
  late final TextEditingController _notities;

  late Agenda _agenda;
  late bool _heleDag;
  late DateTime _start;
  late DateTime _eind;
  late Herhaling _herhaling;
  DateTime? _herhalingTot;

  @override
  void initState() {
    super.initState();
    final b = widget.bestaand;
    _titel = TextEditingController(text: b?.titel ?? '');
    _locatie = TextEditingController(text: b?.locatie ?? '');
    _notities = TextEditingController(text: b?.notities ?? '');

    if (b != null) {
      _agenda = b.agenda;
      _heleDag = b.heleDag;
      _start = b.start;
      _eind = b.eind;
      _herhaling = b.herhaling;
      _herhalingTot = b.herhalingTot;
    } else {
      _agenda = widget.standaardAgenda;
      _heleDag = false;
      _herhaling = Herhaling.geen;
      final nu = DateTime.now();
      final dag = widget.standaardDag ?? nu;
      _start = zelfdeDag(dag, nu)
          ? DateTime(nu.year, nu.month, nu.day, nu.hour + 1)
          : DateTime(dag.year, dag.month, dag.day, 9);
      _eind = _start.add(const Duration(hours: 1));
    }
  }

  @override
  void dispose() {
    _titel.dispose();
    _locatie.dispose();
    _notities.dispose();
    super.dispose();
  }

  void _zetBegin(DateTime nieuw) {
    final duur = _eind.difference(_start);
    _start = nieuw;
    _eind = nieuw.add(duur.isNegative ? const Duration(hours: 1) : duur);
  }

  Future<void> _kiesDatum({required bool begin}) async {
    final huidig = begin ? _start : _eind;
    final gekozen = await showDatePicker(
      context: context,
      initialDate: huidig,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (gekozen == null || !mounted) return;
    setState(() {
      final nieuw = DateTime(gekozen.year, gekozen.month, gekozen.day,
          huidig.hour, huidig.minute);
      if (begin) {
        _zetBegin(nieuw);
      } else {
        _eind = nieuw;
      }
    });
  }

  Future<void> _kiesTijd({required bool begin}) async {
    final huidig = begin ? _start : _eind;
    final gekozen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(huidig),
    );
    if (gekozen == null || !mounted) return;
    setState(() {
      final nieuw = DateTime(huidig.year, huidig.month, huidig.day,
          gekozen.hour, gekozen.minute);
      if (begin) {
        _zetBegin(nieuw);
      } else {
        _eind = nieuw;
      }
    });
  }

  void _wisselHeleDag(bool waarde) {
    setState(() {
      _heleDag = waarde;
      if (!waarde && !_eind.isAfter(_start)) {
        _start = DateTime(_start.year, _start.month, _start.day, 9);
        _eind = _start.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _kiesHerhaling() async {
    final keuze = await showModalBottomSheet<Herhaling>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final h in Herhaling.values)
              ListTile(
                title: Text(h.label),
                trailing: h == _herhaling ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, h),
              ),
          ],
        ),
      ),
    );
    if (keuze != null && mounted) setState(() => _herhaling = keuze);
  }

  Future<void> _kiesHerhalingTot() async {
    final eerste = dagVan(_start);
    var begin = _herhalingTot ?? eerste;
    if (begin.isBefore(eerste)) begin = eerste;
    final gekozen = await showDatePicker(
      context: context,
      initialDate: begin,
      firstDate: eerste,
      lastDate: DateTime(2100),
      helpText: 'Herhalen tot en met',
    );
    if (gekozen != null && mounted) setState(() => _herhalingTot = gekozen);
  }

  void _opslaan() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    var start = _start;
    var eind = _eind;
    if (_heleDag) {
      start = dagVan(start);
      eind = dagVan(eind);
    }
    if (eind.isBefore(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Het einde ligt vóór het begin.')),
      );
      return;
    }

    final b = widget.bestaand;
    final afspraak = Afspraak(
      id: b?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      titel: _titel.text.trim(),
      agenda: _agenda,
      start: start,
      eind: eind,
      heleDag: _heleDag,
      locatie: _locatie.text.trim(),
      notities: _notities.text.trim(),
      herhaling: _herhaling,
      herhalingTot: _herhaling == Herhaling.geen ? null : _herhalingTot,
      uitzonderingen: b == null ? null : {...b.uitzonderingen},
    );

    if (b == null) {
      widget.opslag.toevoegen(afspraak);
    } else {
      widget.opslag.bijwerken(afspraak);
    }
    Navigator.of(context).pop(true);
  }

  Widget _datumRij(String label, DateTime waarde, {required bool begin}) {
    return ListTile(
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => _kiesDatum(begin: begin),
            child: Text('${datumKort(waarde)} ${waarde.year}'),
          ),
          if (!_heleDag)
            TextButton(
              onPressed: () => _kiesTijd(begin: begin),
              child: Text(tijd(waarde)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tot = _herhalingTot;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.bestaand == null ? 'Nieuwe afspraak' : 'Afspraak bewerken'),
        actions: [
          TextButton(onPressed: _opslaan, child: const Text('Bewaar')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextFormField(
                controller: _titel,
                autofocus: widget.bestaand == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Titel',
                  border: OutlineInputBorder(),
                ),
                validator: (w) =>
                    (w == null || w.trim().isEmpty) ? 'Geef een titel in' : null,
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<Agenda>(
                  showSelectedIcon: false,
                  segments: [
                    for (final a in Agenda.values)
                      ButtonSegment<Agenda>(
                        value: a,
                        label: Text(a.naam),
                        icon: Icon(a.icoon, color: a.kleur),
                      ),
                  ],
                  selected: {_agenda},
                  onSelectionChanged: (s) => setState(() => _agenda = s.first),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Hele dag'),
              value: _heleDag,
              onChanged: _wisselHeleDag,
            ),
            _datumRij('Begin', _start, begin: true),
            _datumRij('Einde', _eind, begin: false),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.repeat),
              title: Text(_herhaling.label),
              onTap: _kiesHerhaling,
            ),
            if (_herhaling != Herhaling.geen)
              ListTile(
                leading: const Icon(Icons.event_busy_outlined),
                title: Text(tot == null
                    ? 'Herhalen zonder einddatum'
                    : 'Herhalen tot ${datumKort(tot)} ${tot.year}'),
                trailing: tot == null
                    ? null
                    : IconButton(
                        tooltip: 'Einddatum wissen',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _herhalingTot = null),
                      ),
                onTap: _kiesHerhalingTot,
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _locatie,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Locatie',
                  prefixIcon: Icon(Icons.place_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: TextField(
                controller: _notities,
                minLines: 3,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notities',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
