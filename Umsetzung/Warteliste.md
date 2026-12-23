---
thema: Warteliste
stand: 2026-12-06
status: online, Impressum eingetragen (2026-12-23)
---

# Warteliste

Öffentliche Seite für den Link in der Bio der Social-Media-Profile. Mit Phillip am 2026-12-05 und 2026-12-06 festgelegt.

## Warum
Kalt in den Store stellen bringt kaum Downloads. Bis zum Start (Februar 2027) sammeln wir Leute, die warten. Zuerst ohne Geld: Seite läuft kostenlos bei Cloudflare.

## Beschlüsse
- Kein Absatz über Phillip als Autor von „Das Fundament“.
- Preis steht drauf, aber klar als Option: **Groundset 0 €** (App kostenlos) und **Groundset Plus** freiwillig, **9,99 € im Monat** oder **59,99 € im Jahr** (5 € im Monat, wie in [[Abo]] beschlossen).
- Bonus für die Warteliste: **erster Monat Plus kostenlos**, als goldenes Feld unter den Preisen.
- Handy-Bilder sind echte Screenshots aus der App (Testnutzer „Jonas“, echter Check-in mit Live-Coach): Heute, Antwort vom Coach, Fundament.
- Eintragen nur mit Haken (Einwilligung), keine Cookies, kein Tracking, Schriften lokal.

## Überschrift für Anfänger (2026-12-21)
- Phillip hat Entwurf A gewählt: **„Jeden Montag neu anfangen? Diesmal bleibst du dran.“**
- Text darunter: „Groundset ist dein Coach für Training, Essen und Schlaf. 30 Sekunden am Tag, und du weißt, was heute dran ist. Gemacht für alle, die gerade anfangen.“
- Grund: Zielgruppe sind seit November vor allem Anfänger (siehe [[Kern der App]]).
- Social-Profil dazu: Name @groundset.app, Profilbild = Logo auf dunklem Grund, Link in der Bio = Warteliste.

## Technik
- Code: `code/warteliste/` (Seite, Impressum, Datenschutz, Worker).
- Adresse: https://groundset-warteliste.pzschernack4.workers.dev
- Eintragungen in Cloudflare KV `WARTELISTE`, je E-Mail einmal, mit Zeit, Einwilligung und Herkunft (`?von=instagram` am Link).
- Liste ansehen: `npx wrangler kv key list --binding WARTELISTE` im Ordner `code/warteliste`.

## Offen
- Impressum und Datenschutz: Name, Anschrift und E-Mail eingetragen am 2026-12-23 (auch in App, Beta-Seite und Hilfe). Vor dem Store-Start noch von einem Rechtstexte-Dienst prüfen lassen.
- Kostenlos und Plus sind in [[Abo]] festgelegt: ohne Abo bleiben Eintragen, Check-in, Werte, Muster und der Sonntags-Satz; Plus = Coach jeden Tag und alle KI-Funktionen. Der Warteliste-Bonus (erster Monat Plus) muss beim Start technisch eingelöst werden.
- Eigene Domain (z. B. groundset.de) später, dann auch Bestätigungs-Mail (Double-Opt-in) und Start-Mail an die Liste.

