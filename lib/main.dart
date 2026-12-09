import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models.dart';
import 'opslag.dart';
import 'schermen/agenda_scherm.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final opslag = AgendaOpslag()..laden();
  runApp(AgendaApp(opslag: opslag));
}

class AgendaApp extends StatelessWidget {
  const AgendaApp({super.key, required this.opslag});

  final AgendaOpslag opslag;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agenda',
      debugShowCheckedModeBanner: false,
      locale: const Locale('nl'),
      supportedLocales: const [Locale('nl')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: Hoofdscherm(opslag: opslag),
    );
  }
}

class _Tab {
  const _Tab({
    required this.titel,
    required this.label,
    required this.icoon,
    required this.kleur,
    required this.agendas,
    this.standaardAgenda,
  });

  final String titel;
  final String label;
  final IconData icoon;
  final Color kleur;
  final Set<Agenda> agendas;
  final Agenda? standaardAgenda;
}

class Hoofdscherm extends StatefulWidget {
  const Hoofdscherm({super.key, required this.opslag});

  final AgendaOpslag opslag;

  @override
  State<Hoofdscherm> createState() => _HoofdschermState();
}

class _HoofdschermState extends State<Hoofdscherm> {
  int _index = 0;

  final List<_Tab> _tabs = [
    _Tab(
      titel: "Alle agenda's",
      label: 'Alles',
      icoon: Icons.calendar_month,
      kleur: Colors.indigo,
      agendas: Agenda.values.toSet(),
    ),
    for (final a in Agenda.values)
      _Tab(
        titel: a.naam,
        label: a.naam,
        icoon: a.icoon,
        kleur: a.kleur,
        agendas: {a},
        standaardAgenda: a,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final helderheid = Theme.of(context).brightness;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (final t in _tabs)
            Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: t.kleur,
                  brightness: helderheid,
                ),
              ),
              child: AgendaScherm(
                opslag: widget.opslag,
                titel: t.titel,
                agendas: t.agendas,
                standaardAgenda: t.standaardAgenda,
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(icon: Icon(t.icoon), label: t.label),
        ],
      ),
    );
  }
}
