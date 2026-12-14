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

/// Terms of use (draft 2026-12-12, Phillip "Ja" 2026-12-14). Written by
/// Claude, to be checked by a legal-text service or lawyer before the
/// launch together with the Impressum.
const nutzungStand = 'Stand: Dezember 2026 · Es gilt deutsches Recht.';

const nutzungAbschnitte = <RechtsAbschnitt>[
  RechtsAbschnitt('Kurz gesagt', [
    'Groundset ist ein Coach für deinen Alltag, kein Arzt. Die '
        'Grundfunktionen sind kostenlos, Plus ist ein Abo, das du jederzeit '
        'kündigen kannst.',
  ]),
  RechtsAbschnitt('Wer anbietet', [
    '$verantwortlichName, $verantwortlichStrasse, $verantwortlichOrt, '
        '$verantwortlichMail',
  ]),
  RechtsAbschnitt('Was Groundset ist', [
    'Eine App, in der du deinen Tag einträgst. Ein KI-Coach gibt dir dazu '
        'allgemeine Hinweise zu Training, Ernährung, Schlaf und Mindset.',
    'Die Antworten schreibt eine KI. Sie kann sich irren.',
  ]),
  RechtsAbschnitt('Kein Arzt-Ersatz', [
    'Groundset stellt keine Diagnosen und ersetzt keine Behandlung. Bei '
        'Schmerzen, Krankheit oder Essstörungen geh bitte zum Arzt.',
    'Nutzung ab 16 Jahren.',
  ]),
  RechtsAbschnitt('Kostenlos und Plus', [
    'Eintragen, Check-in, Werte und Muster sind kostenlos. Plus kostet '
        '9,99 € im Monat oder 59,99 € im Jahr, die ersten 7 Tage sind gratis.',
    'Bezahlt und gekündigt wird über den App Store oder Google Play. Das Abo '
        'verlängert sich automatisch, wenn du es nicht mindestens 24 Stunden '
        'vor Ablauf kündigst.',
  ]),
  RechtsAbschnitt('Dein Konto', [
    'Halte deinen Zugang für dich. Du kannst dein Konto jederzeit in den '
        'Einstellungen löschen, dann sind alle Daten weg.',
  ]),
  RechtsAbschnitt('Was nicht erlaubt ist', [
    'Die App missbrauchen, angreifen oder Inhalte hochladen, an denen du '
        'keine Rechte hast.',
  ]),
  RechtsAbschnitt('Haftung', [
    'Wir haften unbeschränkt bei Vorsatz und grober Fahrlässigkeit und bei '
        'Schäden an Leben, Körper und Gesundheit. Sonst nur bei Verletzung '
        'wesentlicher Pflichten und begrenzt auf den typischen Schaden.',
  ]),
  RechtsAbschnitt('Änderungen', [
    'Ändern sich diese Bedingungen, sagen wir es dir vorher in der App.',
  ]),
];

/// "Hilfe und Kontakt": the same page lives on the web under /hilfe/,
/// because Apple asks for a support link.
const hilfeKontakt =
    'Fragen, Probleme oder Ideen: $verantwortlichMail. Wir antworten meist '
    'innerhalb von 2 Tagen.';

const hilfeFragen = <RechtsAbschnitt>[
  RechtsAbschnitt('Wie kündige ich Plus?', [
    'iPhone: Einstellungen › dein Name › Abonnements. Android: Google Play › '
        'Abos.',
  ]),
  RechtsAbschnitt('Ich habe ein neues Handy.', [
    'Melde dich mit derselben E-Mail an, dann kommt deine Sicherung zurück.',
  ]),
  RechtsAbschnitt('Wie lösche ich alles?', [
    'Einstellungen › ganz unten „Konto und alle Daten löschen“.',
  ]),
  RechtsAbschnitt('Ist mein Coach ein Mensch?', [
    'Nein, eine KI. Einen echten Coach kannst du dir zusätzlich dazuholen.',
  ]),
];
