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
