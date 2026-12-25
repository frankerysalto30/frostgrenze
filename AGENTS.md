# Frostgrenze: Anleitung für KI-Modelle

Koop-Winter-Survival in Ego-Perspektive, Godot 4.8, GDScript, Windows. An diesem Projekt arbeiten abwechselnd verschiedene KI-Modelle. Keines erinnert sich an die Gespräche der anderen. **Dieses Repository ist das gemeinsame Gedächtnis.** Was hier nicht steht, ist für das nächste Modell verloren.

Mit **Projektleitung** ist die Person gemeint, der das Repository gehört und die dir Aufträge gibt. Sprich Deutsch mit ihr, verständlich und ohne Fachbegriffe. Sie programmiert nicht selbst, sie spielt und sagt, was sie will.

## Am Anfang jeder Sitzung
1. `git pull`, damit du den neuesten Stand hast.
2. [docs/ki/STAND.md](docs/ki/STAND.md) lesen: was fertig ist, was offen ist, was als Nächstes geplant war.
3. [docs/ki/ENTSCHEIDUNGEN.md](docs/ki/ENTSCHEIDUNGEN.md) lesen: was gewünscht, entschieden oder nur vorgeschlagen ist.
4. Die obersten Einträge in [docs/ki/VERLAUF.md](docs/ki/VERLAUF.md) lesen.
5. Je nach Aufgabe:

| Aufgabe | Lesen |
|---|---|
| Irgendetwas am Code | [docs/ki/TECHNIK.md](docs/ki/TECHNIK.md) (Einrichten, Aufbau, Fallen, Tests, Veröffentlichen) |
| Geschichte, Gegner, Orte, Spielinhalte | [docs/ki/SPIELINHALT.md](docs/ki/SPIELINHALT.md) |
| Neue Ideen, Komfort, Balancing | [docs/ki/VERGLEICH.md](docs/ki/VERGLEICH.md) (was Spieler an ähnlichen Spielen mögen) |
| Modelle, Texturen, Geräusche | [tools/README.md](tools/README.md) |
| Wie das Spiel aussieht | [docs/bilder/](docs/bilder/) |
| Was die Spieler wissen | [ANLEITUNG.txt](ANLEITUNG.txt) |

## Regeln, die immer gelten
- **Alte Spielstände müssen weiter laden.** Es wird schon gespielt. Neue Felder mit `d.get("feld", vorgabe)` lesen. Reihenfolge und Nummern von Bäumen, Fundkisten, Bauteilen und Orten nie ändern, Neues nur hinten anhängen.
- **Eine höhere `config/version` auf `main` geht sofort an alle Spieler.** Nur veröffentlichen, wenn die Projektleitung das möchte und die Tests bestanden sind. Ohne neue Nummer passiert auf `main` nichts.
- **Nur Windows** für Spieler, keine Linux-Ausgabe.
- **Keine lauten oder schrillen Geräusche**, vor allem nicht bei Schritten im Schnee und beim Holzhacken.
- **Nur freie Inhalte:** CC0 oder selbst erstellt, jede Quelle in [LIZENZEN.txt](LIZENZEN.txt) eintragen.
- **Das Repository ist öffentlich.** Keine Namen, Mailadressen, Zugangsdaten, privaten Links oder Chatprotokolle hineinschreiben. Entscheidungen sachlich zusammenfassen.
- **Ehrlich dokumentieren:** Unterscheide, was getestet ist, was nur gebaut ist und was kein Mensch gespielt hat.
- Texte im Spiel sind deutsch, die Spieler werden mit „ihr“ angesprochen.

## Am Ende jeder Sitzung (Pflicht)
Das gilt auch, wenn die Arbeit nicht fertig wurde. Bei langen Sitzungen zwischendurch, denn ein Nutzungslimit kann dich jederzeit unterbrechen.
1. **VERLAUF.md:** oben einen neuen Eintrag nach der Vorlage dort anlegen. Alte Einträge nicht umschreiben.
2. **STAND.md:** auf den neuen Stand bringen, erledigte Punkte entfernen, neue offene Punkte aufnehmen. Die Datei beschreibt nur das Jetzt.
3. **ENTSCHEIDUNGEN.md:** neue Wünsche und Entscheidungen der Projektleitung mit Datum eintragen, auch was abgelehnt wurde.
4. **TECHNIK.md, SPIELINHALT.md, ANLEITUNG.txt** anpassen, falls sich dort Beschriebenes geändert hat.
5. `python3 tools/doku_pruefen.py` ausführen. Es meldet, was fehlt. GitHub prüft dasselbe bei jedem Push auf `main`.
6. Alles committen und pushen. Was nicht auf GitHub liegt, sieht das nächste Modell nicht. Unfertiges auf einen eigenen Zweig pushen und diesen in STAND.md unter „Gerade in Arbeit“ nennen.

Kannst du nicht selbst pushen, gib der Projektleitung die geänderten Dateien vollständig, einschließlich der Dokumente oben, und sag dazu, wohin sie gehören.
