import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'datum.dart';
import 'models.dart';

/// Bewaart alle afspraken op het toestel en meldt wijzigingen aan de schermen.
class AgendaOpslag extends ChangeNotifier {
  static const _sleutel = 'afspraken_v1';

  final List<Afspraak> _afspraken = [];
  bool geladen = false;

  List<Afspraak> get afspraken => List.unmodifiable(_afspraken);

  Future<void> laden() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ruw = prefs.getString(_sleutel);
      if (ruw != null) {
        final lijst = jsonDecode(ruw) as List<dynamic>;
        _afspraken.addAll(
          lijst.map((e) => Afspraak.vanJson(e as Map<String, dynamic>)),
        );
      }
    } catch (e) {
      debugPrint('Laden mislukt: $e');
    }
    geladen = true;
    notifyListeners();
  }

  Future<void> _opslaan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sleutel,
      jsonEncode(_afspraken.map((a) => a.naarJson()).toList()),
    );
  }

  void _gewijzigd() {
    notifyListeners();
    _opslaan();
  }

  void toevoegen(Afspraak a) {
    _afspraken.add(a);
    _gewijzigd();
  }

  void bijwerken(Afspraak a) {
    final i = _afspraken.indexWhere((x) => x.id == a.id);
    if (i >= 0) {
      _afspraken[i] = a;
    } else {
      _afspraken.add(a);
    }
    _gewijzigd();
  }

  void verwijderen(Afspraak a) {
    _afspraken.removeWhere((x) => x.id == a.id);
    _gewijzigd();
  }

  /// Verwijdert alleen deze ene keer van een herhalende afspraak.
  void verwijderVoorval(Voorval v) {
    v.afspraak.uitzonderingen.add(dagSleutel(v.startdag));
    _gewijzigd();
  }

  /// Alle afspraken op [dag] uit de gekozen [agendas], gesorteerd.
  List<Voorval> voorvallenOp(DateTime dag, Set<Agenda> agendas) {
    final resultaat = <Voorval>[];
    for (final a in _afspraken) {
      if (!agendas.contains(a.agenda)) continue;
      final v = a.voorvalOp(dag);
      if (v != null) resultaat.add(v);
    }
    resultaat.sort((a, b) {
      if (a.afspraak.heleDag != b.afspraak.heleDag) {
        return a.afspraak.heleDag ? -1 : 1;
      }
      return a.start.compareTo(b.start);
    });
    return resultaat;
  }
}
