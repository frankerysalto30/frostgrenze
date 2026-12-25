# Frostgrenze (Arbeitstitel)
Koop-Winter-Survival in Egoperspektive, Prototyp für Windows.

**Spielen:** [Frostgrenze-Windows.zip herunterladen](https://github.com/frankerysalto30/frostgrenze/releases/latest/download/Frostgrenze-Windows.zip), entpacken, `Frostgrenze.exe` starten. Danach aktualisiert sich das Spiel bei jedem Start selbst. Anleitung: [ANLEITUNG.txt](ANLEITUNG.txt)

## Mit einer KI weiterarbeiten
Das Projekt ist so angelegt, dass verschiedene KI-Modelle abwechselnd daran arbeiten können. Einstieg für jedes Modell ist [AGENTS.md](AGENTS.md). Fertige Nachrichten zum Kopieren stehen in [docs/ki/STARTNACHRICHT.md](docs/ki/STARTNACHRICHT.md).
- [Stand](docs/ki/STAND.md): was fertig ist und was als Nächstes kommt
- [Verlauf](docs/ki/VERLAUF.md): was wann gemacht wurde
- [Entscheidungen](docs/ki/ENTSCHEIDUNGEN.md): was gewünscht und beschlossen ist
- [Technik](docs/ki/TECHNIK.md), [Spielinhalt](docs/ki/SPIELINHALT.md) (verrät die Geschichte), [Vergleich mit ähnlichen Spielen](docs/ki/VERGLEICH.md)

## Neue Version veröffentlichen
`config/version` in `project.godot` erhöhen und nach `main` pushen. GitHub baut, testet unter Windows und veröffentlicht. Ohne neue Versionsnummer passiert nichts. Wechselt die Godot-Version, müssen alle einmal die ZIP neu laden, sonst reicht das automatische Update.

## Aufbau
Godot 4.8, GDScript. Projektordner in Godot öffnen und starten.
- `scripts/start.gd`: Update beim Spielstart
- `scripts/world.gd`: Welt, Netzwerk (Host entscheidet; `c_*` Bitte an Host, `s_*` Entscheidung an alle, `p_*` Spieler an alle), Spielstand
- `scripts/build.gd` Bauteile, `station.gd` Rätsel, `weather.gd` Wetter, `player.gd` und `enemy.gd` Figuren, `places.gd` Orte und Beute, `game.gd` Gegenstände, Einstellungen, Verbindung
- `scripts/bag.gd` Fächer und Stapel, `inv_ui.gd` Schnellleiste und Inventarfenster
- `scripts/story.gd` Geschichte (alle Texte oben), Orte, Schlösser; `journal.gd` Tagebuch und Funk; `raupe.gd` Schneefahrzeug; `wolf.gd` Wolf; `thrown.gd` Wurfgegenstände; `trip.gd` Finale (Fahrt, Hafen, nächster Winter), `rescue.gd` Rettung im zweiten Winter (Peilgerät, Begleiter), `tapes.gd` Tonbänder, `heart.gd` dritter Winter mit Endgegner, `drop.gd` Versorgungsabwürfe und Lauerer (Test `--part=drop`), `skills.gd` Fertigkeiten (Test `--part=skill`), `jobs.gd` Aufträge, Marken, Händler (Test `--part=jobs`), `nights.gd` besondere Nächte, `dog.gd` Buran (Test `--part=dog`), `dawn.gd` vierter Winter (Test `--part=dawn`, Messung `--part=ringkampf --story`), `legend.gd` Jagd auf drei legendäre Tiere (Test `--part=leg`), `sled.gd` Rodel (Test `--part=rodel`), `omen.gd` Zeichen des Winters und `chron.gd` Errungenschaften (Test `--part=omen`), `post.gd` Horchposten mit Rätsel für zwei (Test `--part=post`), `passage.gd` zweite Karte mit Pass, Hafen und Schiff
- `scripts/orte.gd` Wachturm, Sägewerk, Flugzeugwrack, Kapelle, Eislöcher; `karte.gd` Karte
- `scripts/hud.gd` Anzeige und Markierungen, `ui.gd` Schrift und Aussehen der Bedienelemente, `tracks.gd` Fußspuren, `forest.gd` Wald und Unterholz
- `tools/`: Blender- und Python-Skripte für Modelle, Texturen und Geräusche, siehe [tools/README.md](tools/README.md)

## Tests
Alle auf einmal: `python3 tests/alle.py` (siehe [Technik](docs/ki/TECHNIK.md)). Von Hand:

Argumente nach `--path . --headless --`:
- zu zweit: `--host --test=coop --name=Anna --nospawn --profile=ctA`, gleichzeitig `--join=127.0.0.1 --test=coop --name=Ben --profile=ctB`
- Finale zu zweit: wie oben, beide zusätzlich mit `--part=trip`
- einzeln: `--host --test=solo --part=walk|reach|cold|fight|inv|story|foes|trip|rescue|ton|see|chest|orte|komfort|mine --nospawn --bot`
- Balancing messen: `--host --test=solo --part=bal --day=3 --skill=0.5 --sight=20 --lv=1 --nospawn --bot` (Bot gegen die Nachtwelle, `--lv` 0 leicht, 1 normal, 2 schwer), `--part=eco` (Beute hochrechnen), `--part=hafen --story --winter=0 --skill=0.5` (Bot hält den Hafen; zu zweit beide mit `--zwei`), `--part=pass --story` (Überfälle am Pass), `--part=saenger --story --lures=3` (Endgegner); `--lvl=0|1|2` für leicht, normal, schwer

Lizenzen der verwendeten Grafiken: [LIZENZEN.txt](LIZENZEN.txt)
