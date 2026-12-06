import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bereiche/glas.dart';
import '../ui/coach_style.dart';
import '../ui/coach_widgets.dart';

/// The user's consent to health data and the AI coach (vault
/// Umsetzung/Einwilligung.md). Asked once, right after the name; without
/// it the app does not go on, because it cannot work without both.
class Einwilligung {
  const Einwilligung({required this.gesundheit, required this.ki});

  /// When the user allowed health data to be stored and used.
  final DateTime gesundheit;

  /// When the user allowed entries to go to the AI (Anthropic, USA).
  final DateTime ki;

  Map<String, String> toJson() => {
    'gesundheit': gesundheit.toIso8601String(),
    'ki': ki.toIso8601String(),
  };

  static Einwilligung? fromJson(Object? j) {
    if (j is! Map) return null;
    final g = DateTime.tryParse(j['gesundheit'] as String? ?? '');
    final k = DateTime.tryParse(j['ki'] as String? ?? '');
    if (g == null || k == null) return null;
    return Einwilligung(gesundheit: g, ki: k);
  }
}

const einwilligungKey = 'einwilligung';

Future<Einwilligung?> ladeEinwilligung() async {
  final s = (await SharedPreferences.getInstance()).getString(einwilligungKey);
  if (s == null || s.isEmpty) return null;
  try {
    return Einwilligung.fromJson(jsonDecode(s));
  } on FormatException {
    return null;
  }
}

Future<void> speichereEinwilligung(Einwilligung e) async =>
    (await SharedPreferences.getInstance()).setString(
      einwilligungKey,
      jsonEncode(e.toJson()),
    );

/// "Kein Arzt-Ersatz", shown on the consent screen and in the settings.
const keinArztText =
    'Groundset gibt allgemeine Hinweise zu Training, Ernährung und Schlaf, '
    'keine Diagnose. Bei Schmerzen, Krankheit oder Essstörungen geh bitte '
    'zum Arzt.';

/// "Was mit deinen Daten passiert": three short points, two ticks, one
/// button (Entwurf https://claude.ai/artifact/KLQkAgUhYhRd6q8NKtReTt).
class EinwilligungSeite extends StatefulWidget {
  const EinwilligungSeite({
    super.key,
    required this.onFertig,
    this.clock = DateTime.now,
  });

  /// Called after both ticks and the button, once the consent is saved.
  final ValueChanged<Einwilligung> onFertig;
  final DateTime Function() clock;

  @override
  State<EinwilligungSeite> createState() => _EinwilligungSeiteState();
}

class _EinwilligungSeiteState extends State<EinwilligungSeite> {
  bool _gesundheit = false;
  bool _ki = false;
  bool _speichert = false;

  Future<void> _weiter() async {
    setState(() => _speichert = true);
    final jetzt = widget.clock();
    final e = Einwilligung(gesundheit: jetzt, ki: jetzt);
    await speichereEinwilligung(e);
    if (mounted) widget.onFertig(e);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('einwilligung'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('BEVOR WIR LOSLEGEN', style: CoachStyle.goldLabel),
                const SizedBox(height: 12),
                GoldSchrift(
                  'Was mit deinen Daten passiert',
                  style: CoachStyle.question,
                ),
                const SizedBox(height: 16),
                GlasBox(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      const _Punkt(
                        icon: Icons.favorite_border,
                        titel: 'Gesundheitsdaten',
                        text:
                            'Training, Essen, Schlaf, Gewicht, Stimmung. Bleibt '
                            'auf deinem Handy, mit Konto verschlüsselt in '
                            'Frankfurt gesichert.',
                      ),
                      _linie,
                      const _Punkt(
                        icon: Icons.auto_awesome_outlined,
                        titel: 'Dein Coach ist eine KI',
                        text:
                            'Claude von Anthropic schreibt die Antworten. Deine '
                            'Einträge gehen dafür verschlüsselt in die USA, '
                            'nicht zum Training der KI. Wenn du willst, holst '
                            'du dir zusätzlich einen echten Coach dazu, der dir '
                            'selbst antwortet.',
                      ),
                      _linie,
                      const _Punkt(
                        icon: Icons.medical_services_outlined,
                        titel: 'Kein Arzt',
                        text:
                            'Allgemeine Hinweise, keine Diagnose. Bei '
                            'Beschwerden geh zum Arzt.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _Haken(
                  key: const ValueKey('haken-gesundheit'),
                  an: _gesundheit,
                  text:
                      'Groundset darf meine Gesundheitsdaten speichern und für '
                      'meinen Coach nutzen.',
                  onTap: () => setState(() => _gesundheit = !_gesundheit),
                ),
                _Haken(
                  key: const ValueKey('haken-ki'),
                  an: _ki,
                  text:
                      'Meine Einträge dürfen dafür an die KI von Anthropic (USA) '
                      'gehen.',
                  onTap: () => setState(() => _ki = !_ki),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        MainButton(
          key: const ValueKey('einwilligung-los'),
          gold: true,
          label: "Einverstanden, los geht's",
          onPressed: _gesundheit && _ki && !_speichert ? _weiter : null,
        ),
        const SizedBox(height: 8),
        Text(
          'Widerrufen geht jederzeit in den Einstellungen.',
          textAlign: TextAlign.center,
          style: Glas.tSoft,
        ),
      ],
    );
  }

  static const _linie = Divider(height: 1, thickness: 1, color: Glas.edge);
}

class _Punkt extends StatelessWidget {
  const _Punkt({required this.icon, required this.titel, required this.text});

  final IconData icon;
  final String titel;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 20, color: CoachStyle.goldLight),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titel, style: Glas.tText.copyWith(fontSize: 14)),
              const SizedBox(height: 2),
              Text(text, style: Glas.tSoft.copyWith(fontSize: 13)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Haken extends StatelessWidget {
  const _Haken({
    super.key,
    required this.an,
    required this.text,
    required this.onTap,
  });

  final bool an;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: an,
    button: true,
    label: text,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: an ? CoachStyle.goldTextGradient : null,
                border: Border.all(color: CoachStyle.goldLight, width: 1.5),
              ),
              child: an
                  ? const Icon(Icons.check, size: 15, color: Color(0xFF2A1F14))
                  : null,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                text,
                style: Glas.tText.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
