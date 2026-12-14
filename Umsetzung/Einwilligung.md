---
thema: Einwilligung
stand: 2026-12-06
status: übernommen, Datenschutzerklärung gebaut
---

# Einwilligung (Datenschutz vor dem Start)

Mit Phillip am 2026-12-06 festgelegt. Nötig für den Store, weil die App Gesundheitsdaten verarbeitet und die Antworten von einer KI kommen. Gehört zur Vorbereitung für den Start, siehe [[Warteliste]] und [[Abo]].

## Was der Nutzer sieht
- Neue Nutzer: nach dem Namen, vor Frage 1 eine Seite „Was mit deinen Daten passiert“.
- Drei Punkte im Glas-Kasten:
  1. **Gesundheitsdaten**: Training, Essen, Schlaf, Gewicht, Stimmung bleiben auf dem Handy, mit Konto verschlüsselt in Frankfurt gesichert.
  2. **Dein Coach ist eine KI**: Claude von Anthropic schreibt die Antworten, die Einträge gehen dafür verschlüsselt in die USA, nicht zum Training der KI. Wer will, holt sich zusätzlich einen echten Coach dazu (siehe [[Privatcoach]]).
  3. **Kein Arzt**: allgemeine Hinweise, keine Diagnose; bei Schmerzen, Krankheit oder Essstörungen zum Arzt.
- Zwei Haken (Gesundheitsdaten, KI-Coach), Knopf „Einverstanden, los geht's“ erst aktiv, wenn beide gesetzt sind.
- Wer schon drin ist (auch Phillip), wird einmal beim nächsten Öffnen gefragt.
- Einstellungen › Datenschutz: zeigt, seit wann beides erlaubt ist, Hinweis zum Widerrufen (Konto und Daten löschen) und „Kein Arzt-Ersatz“.

## Nur was nötig ist
Keine Extra-Schalter, keine Werbe-Einwilligung, kein Cookie-Banner (die App setzt keine Tracker).

## Stand im Code
- `code/lib/datenschutz/einwilligung.dart` (Seite, Speicherung unter `einwilligung`, Text `keinArztText`)
- `code/lib/onboarding/onboarding_flow.dart` (Schritt nach dem Namen)
- `code/lib/main.dart` (einmalige Abfrage für bestehende Nutzer)
- `code/lib/konto/konto_einstellungen.dart` (Datenschutz-Seite)
- Test `code/test/einwilligung_test.dart`

## Datenschutzerklärung und Impressum (2026-12-07)
Entwurf https://claude.ai/artifact/P9EK2o6YAm8tVwKPJbhgnz, Phillip „okay“. Einstellungen › Datenschutz zeigt unter den Einwilligungs-Daten die ganze Erklärung in kurzen Glas-Kästen (Kurz gesagt, Verantwortlich, Was gespeichert wird, Wohin: Supabase Frankfurt, Anthropic, Cloudflare, Resend, Firebase; was auf dem Handy bleibt, echter Coach, wie lange, Rechte). Einstellungen › Impressum mit Platzhaltern. Texte in `code/lib/datenschutz/rechtstexte.dart`, Name und Adresse dort an einer Stelle.

## Offen
- Phillips Name, Adresse und E-Mail eintragen (App und [[Warteliste]]).
- Vor dem Start einmal von einem Datenschutz-Generator oder Anwalt prüfen lassen.


## Nutzungsbedingungen und Hilfe (2026-12-14)

Phillip „Ja“ zum Entwurf vom 2026-12-12. In den Einstellungen unter „Deine Daten“ › Nutzungsbedingungen und unter „Hilfe“ › Hilfe und Kontakt (Kontakt, Feedback-Knopf, 4 häufige Fragen). Die Hilfe-Seite steht auch im Web unter /hilfe/, weil Apple einen Support-Link verlangt. Texte in `code/lib/datenschutz/rechtstexte.dart`.

- Geschrieben von Claude, nicht von einem Anwalt. Vor dem Start zusammen mit Impressum und Datenschutz von einem Rechtstexte-Service oder Anwalt prüfen lassen.
- „Käufe wiederherstellen“ kommt in die Hilfe, sobald die echte Bezahlung über Apple eingebaut ist.
