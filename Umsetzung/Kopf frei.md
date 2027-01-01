---
title: Kopf frei
tags: [umsetzung, mindset]
status: gebaut (Entwurf 3)
datum: 2027-01-01
---

# Kopf frei

Hilft bei Grübeln, Angst vor der Zukunft und dem Gefühl, nicht genug zu tun oder zu sein. Phillip wollte dafür etwas **ganz Kleines, aber Wirksames**, damit die App nicht unübersichtlich wird (2026-12-31). Entwurf: https://claude.ai/artifact/R7DK3QbJ3kymgUuBVQfJpd, Phillip wählte **A** (2027-01-01).

## Entwurf 3 (gilt, 2027-01-01)
Nach der ersten Version (Karte + drei Kästen) fand Phillip es „zu unübersichtlich“: **clean, wenig, aber intensiv und persönlich**. Entwurf 3: https://claude.ai/artifact/6CouhK7mZ4biFETCwwuTLg, Phillip „ja“.

1. **Einstieg:** eine schmale Zeile oben auf der Ruhe-Seite: „Zu viel im Kopf? · Kopf frei ›“. Mit übernommenem Schritt steht dort der Schritt mit Kreis zum Abhaken.
2. **Rausschreiben:** dunkler Vollbild-Moment, nur „Was geht dir gerade durch den Kopf, <Name>?“, ein Feld, „Loslassen“.
3. **Loslassen:** die Worte sinken und verschwinden, eine Wurzel wächst von unten, ein Atemkreis (Einatmen … Ausatmen …), mindestens gut 4 Sekunden.
4. **Der Coach:** Foto + drei persönliche Sätze (Name, Schwere rausnehmen, sein Warum/Ziel und was schon klappt, z. B. Tage am Stück, zurück auf den Weg). Darunter ein Schritt: „Heute nur: …“ tippen legt ihn in „Heute dran“.
5. Klein darunter: Telefonseelsorge. Bei Krisentext kein Schritt, sondern deutlicher Hinweis (Telefonseelsorge, 112).

Coach-Server: `kopfFreiPrompt` gibt `nachricht`, `schritt`, `krise`; die App schickt `erfolg` (Tage am Stück) mit.

## Erste Version (ersetzt)
## Idee
Kein neuer Bereich: aus „Sorgen abgeben“ auf der Ruhe-Seite von [[Mindset komplett|Mindset]] wird „Kopf frei“.

## Ablauf
1. **Karte ganz oben auf der Ruhe-Seite**: „Zu viel im Kopf?“ mit Knopf „Kopf frei machen“. Auf Heute kommt nichts dazu.
2. **Rausschreiben**: ein Feld, „Abgeben“.
3. **Antwort vom Coach** mit nur drei Dingen:
   - „Liegt bei dir“ und „Liegt nicht bei dir“ (je höchstens 10 Wörter)
   - „Mit Abstand“: ein Satz, der das Ganze einordnet
   - „Ein Schritt für heute“: höchstens 10 Minuten, Knopf „Mach ich heute“
4. „Mach ich heute“ setzt den Schritt **einmal** in „Heute dran“ (Sonnenbogen und Dein Tag, eine halbe Stunde nach jetzt). Auf der Ruhe-Karte steht er mit einem Kreis zum Abhaken.
5. Klein unter jeder Antwort: Hinweis auf die Telefonseelsorge (0800 111 0 111).

## Sicherheit
- Keine Therapie, keine Diagnosen, bei Gesundheit „geh zum Arzt“.
- Klingt der Text nach akuter Gefahr, gibt der Coach **keinen Schritt**, sondern die Seite zeigt deutlich: Telefonseelsorge, im Notfall 112.

## Technik
- App: `code/lib/mindset/ruhe.dart` (`KopfFreiSeite`), Karte über `BOben` in `bereich_seite.dart`, Schritt in `MindsetDaten.kopfSchritt`, Punkt `kopf` in `_tagesPunkte`.
- Coach-Server: Route `/mindset` mit `art: kopffrei` (`kopfFreiPrompt`). Die alte Route `sorgen` bleibt für ältere App-Versionen.
- „Als Stein auf den Berg“ fällt hier weg, damit es nur einen Weg gibt.
