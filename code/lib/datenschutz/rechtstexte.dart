/// Privacy policy and Impressum shown in the settings (vault
/// Umsetzung/Einwilligung.md, draft 2026-12-07). Name and address are
/// placeholders until Phillip fills them in, same as on the waitlist.
library;

/// Who is responsible. Replace the placeholders before the launch.
const verantwortlichName = '[Vorname Nachname]';
const verantwortlichStrasse = '[Straße und Hausnummer]';
const verantwortlichOrt = '[PLZ Ort]';
const verantwortlichMail = '[E-Mail-Adresse]';

const datenschutzStand = 'Stand: Dezember 2026';

/// One box of the privacy page: heading + paragraphs.
class RechtsAbschnitt {
  const RechtsAbschnitt(this.titel, this.absaetze);
  final String titel;
  final List<String> absaetze;
}

const datenschutzAbschnitte = <RechtsAbschnitt>[
  RechtsAbschnitt('Kurz gesagt', [
    'Deine Einträge liegen auf deinem Handy. Mit Konto werden sie '
        'verschlüsselt in Frankfurt gesichert. Für die Antworten deines '
        'Coaches gehen sie an die KI von Anthropic. Keine Werbung, kein '
        'Tracking, kein Verkauf von Daten.',
  ]),
  RechtsAbschnitt('Wer verantwortlich ist', [
    '$verantwortlichName, $verantwortlichStrasse, $verantwortlichOrt, '
        '$verantwortlichMail',
  ]),
  RechtsAbschnitt('Was die App speichert', [
    'Name, Ziel und Antworten aus dem Fragebogen, Check-ins, Training, '
        'Essen, Gewicht, Schlaf, Stimmung, Fortschrittsfotos und Form-Videos.',
    'Das sind Gesundheitsdaten. Wir nutzen sie nur für deinen Coach, auf '
        'Grundlage deiner Einwilligung (Art. 9 Abs. 2 a und Art. 6 Abs. 1 a '
        'DSGVO).',
  ]),
  RechtsAbschnitt('Wohin deine Daten gehen', [
    'Supabase (Server in Frankfurt): Konto und verschlüsselte Sicherung.',
    'Anthropic (USA): schreibt die Coach-Antworten. Bekommt nur, was der '
        'Coach gerade braucht, nicht zum Training der KI.',
    'Cloudflare: leitet die Anfragen an den Coach weiter, speichert sie '
        'nicht. Nur was du über den Feedback-Knopf schickst, wird dort '
        'gespeichert.',
    'Resend (USA): verschickt deinen Anmelde-Code per E-Mail.',
    'Google Firebase: nur auf Android, für Mitteilungen vom echten Coach.',
    'Für die Übertragung in die USA gelten das EU-US Data Privacy Framework '
        'oder EU-Standardvertragsklauseln.',
  ]),
  RechtsAbschnitt('Bleibt auf deinem Handy', [
    'Apple Health, Health Connect und dein Kalender werden nur auf dem Handy '
        'gelesen, wenn du sie verbindest. Wecker und Erinnerungen laufen auf '
        'dem Handy.',
  ]),
  RechtsAbschnitt('Echter Coach', [
    'Wenn du dir einen echten Coach dazuholst, sieht er deine Nachrichten an '
        'ihn und was du ihm freigibst.',
  ]),
  RechtsAbschnitt('Wie lange', [
    'Solange du dein Konto hast. Löschst du es in den Einstellungen, wird '
        'alles sofort vom Server gelöscht, auch die Sicherung.',
  ]),
  RechtsAbschnitt('Deine Rechte', [
    'Auskunft, Berichtigung, Löschung, Einschränkung, Datenübertragung, '
        'Widerruf deiner Einwilligung und Beschwerde bei einer '
        'Datenschutz-Aufsichtsbehörde.',
    'Herunterladen: „Meine Daten herunterladen“ in den Einstellungen. '
        'Widerrufen und löschen: „Konto und alle Daten löschen“ ganz unten.',
  ]),
];

const impressumAbschnitte = <RechtsAbschnitt>[
  RechtsAbschnitt('Angaben nach § 5 DDG', [
    '$verantwortlichName\n$verantwortlichStrasse\n$verantwortlichOrt',
  ]),
  RechtsAbschnitt('Kontakt', ['E-Mail: $verantwortlichMail']),
  RechtsAbschnitt('Verantwortlich für den Inhalt', [
    '$verantwortlichName, Anschrift wie oben',
  ]),
];
