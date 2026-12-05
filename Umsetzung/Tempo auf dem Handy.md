---
titel: Tempo auf dem Handy
datum: 2026-11-29
status: gebaut
tags: [umsetzung, technik]
---

# Tempo auf dem Handy

Phillip 2026-11-29: Die App laggt auf dem Handy manchmal, Tippen und Bedienen ist langsam.

## Was bremste
- Jede ruhige Dauer-Bewegung (Licht im Hintergrund, drehende Kreise, Wurzelnetz, Sonnenbogen-Countdown, Atmen) ließ das Handy den **ganzen Bildschirm samt Glas-Unschärfe** neu malen, teils 60 Mal pro Sekunde, auch wenn man nichts tut.
- Gemessen (Handy simuliert, 4x langsamer): Prozessor dauernd 100 % beschäftigt, auch beim Antippen.

## Was jetzt anders ist (Aussehen bleibt gleich)
- Ein gemeinsamer ruhiger Takt (`lib/ui/takt.dart`): alle langsamen Bewegungen laufen mit 15 Schritten pro Sekunde, alle zusammen in einem Bild.
- Flüssige Bilder nur, solange etwas schnell ist: Einblenden, Funken, Ziehen der Sonne, Welle.
- **Solange ein Finger auf dem Bildschirm ist, kurz danach und während ein Textfeld offen ist, hält die ruhige Bewegung an.** Das Handy hat dann seine ganze Kraft fürs Tippen und Schreiben. Danach geht sie da weiter, wo sie war.

## Ergebnis (gemessen)
- Beim Antippen: Prozessor 101 % -> 18 %, Bildrate 7 -> 61 Bilder pro Sekunde.
- In Ruhe: Prozessor etwas weniger (101 % -> 95 %), weil die Glas-Unschärfe teuer bleibt.

## Falls es noch hakt
Nächster Schritt wäre ein leichteres Glas (ohne echte Unschärfe). Das verändert den Look, darum erst zeigen.
Siehe auch [[Umbau]], [[Beta]].

## Schritt 2 (2026-11-29 abends)
Phillip: "aufm handy laggts maximal". Gemessen: Jedes Bild der ruhigen Bewegung ist teuer, solange sie läuft, ist das Handy voll beschäftigt.
- In der Web-App (iPhone) läuft die ruhige Bewegung nach dem Öffnen einer Seite und nach jeder Berührung **8 Sekunden**, dann steht sie still. Der Countdown in der Sonne läuft trotzdem jede Sekunde weiter. Die echte App (Android) bewegt sich weiter dauerhaft.
- In der Web-App liegt das Glas auf einem ruhigen, dunklen Grund statt auf echter Live-Unschärfe (`lib/ui/glas_filter.dart`). Sieht auf dem dunklen Hintergrund fast gleich aus, beim Scrollen spart das viel.
- Gemessen in Ruhe: Heute 96 % -> 25 %, Fundament 101 % -> 30 % Prozessor.

## Schritt 3 (2026-12-05)
Phillip schickte Screenshots: die ganze App war nach oben links verschoben und am Rand abgeschnitten, und es ruckelte weiter.
- Ursache Verschiebung: Safari schiebt nach dem Tippen die Seite weg und lässt sie dort. Jetzt ist die Seite festgesetzt und springt nach dem Verlassen eines Feldes wieder an ihren Platz (`web/index.html`).
- Auf dem iPhone malt die Web-App jetzt mit 2 statt 3 Pixeln pro Punkt: gut halb so viel Arbeit pro Bild, kaum sichtbar weniger scharf.
- Ehrlich: Die Web-App wird auf dem iPhone nie ganz so flüssig wie eine echte App. Ganz flüssig geht nur mit der echten iPhone-App (TestFlight, Apple-Entwicklerkonto 99 € im Jahr).

## Schritt 4 (2026-12-05): Wechsel zu Fundament
Phillip: Nur der Wechsel von Heute zu Fundament ruckelt noch.
- Ursache: Das große Wurzelbild mit seinem weichen Leuchten wurde bei jedem Bild komplett neu gemalt, beim Hereinwachsen zusätzlich durch eine eigene Ebene.
- Jetzt (nur Web-App): Wurzeln und Leuchten werden einmal vorgezeichnet, sobald die Seite steht, und für weitere Besuche behalten. Das Hereinwachsen schneidet einfach ab, statt weich zu maskieren; die Lichtlinie verdeckt die Kante. Beim ersten Öffnen blendet das Leuchten weich ein, sobald es fertig ist.
- Gemessen (4x langsamer simuliert, 4 s nach dem Tippen): erstes Öffnen 26 -> 45 Bilder, jedes weitere 26 -> etwa 85 Bilder. Look bleibt gleich.
