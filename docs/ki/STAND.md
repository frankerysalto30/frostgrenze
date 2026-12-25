# Aktueller Stand

Diese Datei beschreibt nur das Jetzt. Was früher war, steht in [VERLAUF.md](VERLAUF.md).

- **Version online:** 0.9.11
- **Zuletzt aktualisiert:** 25.12.2026
- **Gerade in Arbeit:** nichts. Es gibt keinen halbfertigen Code auf anderen Zweigen.
- **Pause:** Die Projektleitung hat am 25.12.2026 eine Pause für die Arbeit am Spiel gewünscht. Erst weiterbauen, wenn sie dir einen Auftrag gibt.

## Was es gibt
Das Spiel ist von Anfang bis Ende spielbar: vier Winter mit eigener Geschichte, Finale mit Fahrt über den Pass, Basisbau, Kälte, Kampf, Rätsel, Aufträge, Händler, Hund, Errungenschaften, vier Welten mit Sicherungen, wählbare Schwierigkeit und eigene Regeln, Fotomodus, automatische Updates. Einzelheiten: [SPIELINHALT.md](SPIELINHALT.md).

## Als Nächstes geplant
Von der KI geplant, noch kein Code vorhanden, von der Projektleitung nicht ausdrücklich bestellt:
1. **Fahrzeuge und Wracks neu bauen.** Lastwagen (`places.gd`), Linienbus und Flugzeugwrack (`orte.gd`) und Pistenraupe (`raupe.gd`) bestehen noch aus glatten Kästen. Geplant: in Blender mit runden Blechen, Fensterrahmen, Reifenprofil, Plane und Innenraum. Kollision und Maße beibehalten, Materialnamen aus `mats.gd` verwenden.
2. **Neue Gegner- und Waffenmechaniken, Fallen und wiederkehrende Ereignisse** im Tal.

## Offene Fragen an die Projektleitung
- Gefallen Endziel, Ende und die vier Kapitel? Alles davon ist ein Vorschlag der KI.
- Sind Nächte, Pass, Hafen und Endgegner zu leicht oder zu schwer?
- Wie flüssig läuft es, und klappt das Spielen übers Internet?
- Bleibt der Arbeitstitel „Frostgrenze“?

## Nicht geprüft
- Bildrate auf einer echten Grafikkarte, auch die automatische Auflösung (`Game.dyn_next`).
- Spielen übers Internet und die Portfreigabe am Router (UPnP).
- Schwierigkeit: nur mit Bots gemessen. Von Menschen bestätigt ist nur, dass 0.2 läuft, dass die Geräusche seit 0.3 passen und dass die Grafik bis 0.7 besser wurde.
- Klang: Eine KI kann Geräusche messen, aber nicht hören.

## Bekannte Kleinigkeiten
- ANLEITUNG.txt nennt 33 Errungenschaften, in `chron.gd` stehen 35. Beim nächsten Update berichtigen.
- Beim ersten Import meldet Godot fünfmal „UVs are required to generate tangents“. Das ist harmlos.
