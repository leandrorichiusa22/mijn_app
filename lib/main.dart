import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MijnApp());
}

class MijnApp extends StatelessWidget {
  const MijnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mijn Taken',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const TakenScherm(),
    );
  }
}

/// Eén taak in de lijst.
class Taak {
  Taak({required this.titel, this.klaar = false, DateTime? aangemaakt})
      : aangemaakt = aangemaakt ?? DateTime.now();

  String titel;
  bool klaar;
  final DateTime aangemaakt;

  Map<String, dynamic> naarJson() => {
        'titel': titel,
        'klaar': klaar,
        'aangemaakt': aangemaakt.toIso8601String(),
      };

  factory Taak.vanJson(Map<String, dynamic> json) => Taak(
        titel: json['titel'] as String,
        klaar: json['klaar'] as bool? ?? false,
        aangemaakt: DateTime.tryParse(json['aangemaakt'] as String? ?? ''),
      );
}

class TakenScherm extends StatefulWidget {
  const TakenScherm({super.key});

  @override
  State<TakenScherm> createState() => _TakenSchermState();
}

class _TakenSchermState extends State<TakenScherm> {
  static const _opslagSleutel = 'taken';

  final List<Taak> _taken = [];
  bool _laden = true;

  @override
  void initState() {
    super.initState();
    _ladenUitOpslag();
  }

  Future<void> _ladenUitOpslag() async {
    final prefs = await SharedPreferences.getInstance();
    final ruw = prefs.getString(_opslagSleutel);
    if (ruw != null) {
      final lijst = jsonDecode(ruw) as List<dynamic>;
      _taken.addAll(
        lijst.map((e) => Taak.vanJson(e as Map<String, dynamic>)),
      );
    }
    if (!mounted) return;
    setState(() => _laden = false);
  }

  Future<void> _opslaan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _opslagSleutel,
      jsonEncode(_taken.map((t) => t.naarJson()).toList()),
    );
  }

  void _wijzig(VoidCallback actie) {
    setState(actie);
    _opslaan();
  }

  Future<void> _taakDialoog({Taak? bestaand}) async {
    final controller = TextEditingController(text: bestaand?.titel ?? '');
    final resultaat = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(bestaand == null ? 'Nieuwe taak' : 'Taak bewerken'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Wat moet er gebeuren?'),
          onSubmitted: (waarde) => Navigator.pop(context, waarde),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuleren'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Opslaan'),
          ),
        ],
      ),
    );

    final titel = resultaat?.trim() ?? '';
    if (!mounted || titel.isEmpty) return;

    _wijzig(() {
      if (bestaand == null) {
        _taken.insert(0, Taak(titel: titel));
      } else {
        bestaand.titel = titel;
      }
    });
  }

  void _verwijder(Taak taak) {
    final index = _taken.indexOf(taak);
    _wijzig(() => _taken.remove(taak));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${taak.titel}" verwijderd'),
          action: SnackBarAction(
            label: 'Ongedaan maken',
            onPressed: () => _wijzig(() => _taken.insert(index, taak)),
          ),
        ),
      );
  }

  void _wisAfgevinkt() {
    _wijzig(() => _taken.removeWhere((t) => t.klaar));
  }

  @override
  Widget build(BuildContext context) {
    final open = _taken.where((t) => !t.klaar).toList();
    final klaar = _taken.where((t) => t.klaar).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mijn Taken'),
        actions: [
          if (klaar.isNotEmpty)
            IconButton(
              tooltip: 'Afgevinkte taken wissen',
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: _wisAfgevinkt,
            ),
        ],
      ),
      body: _laden
          ? const Center(child: CircularProgressIndicator())
          : _taken.isEmpty
              ? const _LegeLijst()
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    _Kop('Te doen (${open.length})'),
                    ...open.map(_taakRij),
                    if (klaar.isNotEmpty) ...[
                      _Kop('Klaar (${klaar.length})'),
                      ...klaar.map(_taakRij),
                    ],
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _taakDialoog(),
        icon: const Icon(Icons.add),
        label: const Text('Taak'),
      ),
    );
  }

  Widget _taakRij(Taak taak) {
    return Dismissible(
      key: ObjectKey(taak),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Icon(Icons.delete_outline),
      ),
      onDismissed: (_) => _verwijder(taak),
      child: CheckboxListTile(
        value: taak.klaar,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (waarde) => _wijzig(() => taak.klaar = waarde ?? false),
        title: GestureDetector(
          onLongPress: () => _taakDialoog(bestaand: taak),
          child: Text(
            taak.titel,
            style: taak.klaar
                ? const TextStyle(
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _Kop extends StatelessWidget {
  const _Kop(this.tekst);
  final String tekst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        tekst,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _LegeLijst extends StatelessWidget {
  const _LegeLijst();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Nog geen taken.\nTik op "+ Taak" om te beginnen.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
