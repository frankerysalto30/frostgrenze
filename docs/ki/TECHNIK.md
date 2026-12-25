# Technik

## Einrichten
Nötig sind Git, Python 3 und **Godot 4.8 stable** (Standard, nicht .NET): [godotengine.org/download](https://godotengine.org/download). Genau diese Version, denn sie steht auch in `.github/workflows/release.yml`.

```
git clone https://github.com/frankerysalto30/frostgrenze
cd frostgrenze
godot --headless --path . --import      # einmal nach dem Klonen, etwa 20 Sekunden
godot --path .                          # Spiel starten
python3 tests/alle.py                   # alle Tests, etwa 6 Minuten
```
Es gibt keine weiteren Abhängigkeiten und keine Geheimnisse. Alle Modelle, Texturen, Bilder und Geräusche liegen fertig in `assets/`. Blender braucht nur, wer Modelle ändert: [tools/README.md](../../tools/README.md).

## Aufbau
Fast alles entsteht im Code. `scenes/` enthält nur zwei leere Hüllen (`start.tscn` sucht Updates, `main.tscn` ist das Menü). Die meisten Dateien in `scripts/` beginnen mit einem Kommentar, der sie erklärt.

| Bereich | Dateien |
|---|---|
| Start, Updates, Menü | `start.gd`, `main.gd`, `settings.gd`, `ui.gd` (Aussehen aller Bedienelemente) |
| Global (Autoload) | `game.gd` = `Game` (Einstellungen, Tasten, Gegenstände, Verbindung, Spielstanddateien), `world.gd` = `World` (Welt, Netzwerk, Speichern), `sfx.gd` = `Sfx` |
| Spieler | `player.gd`, `arms.gd` (Ich-Sicht), `human.gd` (Figur), `bag.gd` (Fächer), `skills.gd`, `sled.gd`, `thrown.gd`, `photo.gd` |
| Anzeige | `hud.gd`, `inv_ui.gd`, `journal.gd`, `karte.gd`, `parts.gd` (Baumenü), `tips.gd` |
| Bauen | `build.gd` (Teile, Kosten, Raster), `structure.gd` |
| Gelände, Wetter | `terrain.gd`, `forest.gd`, `weather.gd`, `tracks.gd`, `shaders/` |
| Bauen von Netzen | `geo.gd` (Grundkörper, `prop()`), `mats.gd` (alle Materialien), `act.gd` (Benutzbares) |
| Orte | `places.gd` (Hütte, Lager, Hof), `station.gd` (Relaisstation 7), `orte.gd`, `mine.gd`, `post.gd`, `finds.gd` |
| Gegner, Tiere | `enemy.gd` (Werte in `KINDS`, Verhalten), `wolf.gd`, `legend.gd`, `dog.gd` |
| Geschichte | `story.gd` (Texte, Zustand), `raupe.gd`, `trip.gd` (Finale), `passage.gd` (zweite Karte), `rescue.gd`, `heart.gd`, `dawn.gd`, `tapes.gd` |
| Langzeit | `jobs.gd`, `nights.gd`, `omen.gd`, `chron.gd`, `drop.gd` |

### Netzwerk
ENet über UDP-Port 24555, bis zu 4 Spieler. **Der Host entscheidet alles.** Die Vorsilbe sagt, wer spricht:
- `c_*`: Bitte eines Spielers an den Host. Der Host prüft sie immer.
- `s_*`: Entscheidung des Hosts an alle.
- `p_*`: Spieler an alle (Position, Bewegung).

Alle brauchen dieselbe Version, `c_hello` lehnt andere ab. Gelände und Wald entstehen auf jedem Rechner aus demselben festen Startwert und werden nicht übertragen. Darum darf dort keine zusätzliche Zufallszahl mitten in die Reihe geraten.

### Zustand und Spielstand
- Gespeichert wird beim Host in `World.save_game()`, geladen in `World._load()`. Dateien: `user://welt.sav` (Welt 1), `welt_2.sav` bis `welt_4.sav`, dazu `.alt1` bis `.alt5` als Sicherungen. Unter Windows liegt das in `%APPDATA%\Godot\app_userdata\Frostgrenze`.
- Geschichte und Langzeit liegen in `World.story.state`. Jedes Modul nennt seine Felder in `FRESH`. Orte liegen in `World.orte.state`.
- Spielerdaten liefert `Player.data()`, zugeordnet über den Namen.
- `SAVE_V` steht seit Beginn auf 1. Wer es erhöht, macht alle alten Welten unlesbar.

### Nützliche Schnittstellen
- Kosten: `p.has()` prüft, `p.pay()` zahlt, beide mit nahen Truhen. `p.have(id)` ist Rucksack plus Truhen, `p.count(id)` nur Rucksack.
- Schwierigkeit: `World.lv()` mit `num, hp, dmg, cold, day, storm, loot, loss`. `num` kann 0 sein (keine Angriffe). Für Gruppengrößen in der Geschichte `Trip.sized()`.
- Zeichen des Winters: `World.story.omen.f("kennung", faktor)` und `is_("kennung")`.
- Errungenschaft: `World.story.chron.hit("zähler")` und eine Zeile in `Chron.DEFS`.
- Markierungen: `World.story.marks()` und `hud.marks`. Ziele: `World.story.goals()`.
- Gescannte Gegenstände: `Geo.prop("name", Position, Drehung, Schnee, fest, Größe)`.
- Tastennamen in Texten als `{use}`, `{journal}` und so weiter, ausgegeben über `Game.txt()`. Nie „E“ fest hineinschreiben.
- Neuer Gegenstand: `Game.INFO` und Bild in `assets/icons/`. Neues Bauteil: `Build.DEFS`, hinten in `Build.ORDER`, Bild `b_name.png`.
- Unter y = -40 gilt `Orte.deep()`: kein Wetter, keine Nachtwelle.

## Fallen
- **Einzeiliges `else` in GDScript:** Bei `if a: x; if b: y` mit folgendem `else` gehört das `else` zum inneren `if`. Das hat hier mehrfach Fehler verursacht. Der Test `cold` findet einen davon.
- **Nummern in Spielständen:** Bäume, Fundkisten (`Places.loot_spots`, `Orte.spots`) und Kennungen nie umsortieren, nur hinten anhängen.
- **Belegte Stellen im Tal:** Vor einem neuen Ort `Terrain.PADS`, `Terrain.PATHS`, `Orte.WANT*`, `Heart.HOLE`, `Rescue.CAND` und die Schlitten in `story.gd` prüfen. Übersicht in [SPIELINHALT.md](SPIELINHALT.md).
- **Skelett:** Koloss, Heuler und Sänger hängen Eisplatten an `upperarm`, `lowerarm`, `spine_03` und `Head` und nutzen die Bewegungen `z_idle`, `z_walk`, `z_attack`, `jog` und `death`.
- **Bilder außerhalb von `assets/`:** Godot importiert jedes Bild im Projekt und packt es ins Spiel. `docs/` und `tools/` enthalten deshalb eine Datei `.gdignore` (`build/` bekommt sie von `tests/alle.py`). Nicht löschen.
- **Pass und Hafen** sind eine zweite Karte bei x = 3000. `Terrain.height()` und `is_ice()` leiten ab x > 1000 dorthin um.
- **Testmodus:** `--nospawn` schaltet Gegner und viele Ereignisse ab, `--story` schaltet die der Geschichte wieder ein.

## Tests
`python3 tests/alle.py` lässt alles laufen. Einzelne Teile: `python3 tests/alle.py cold story coop`. Findet er Godot nicht, hilft `--godot PFAD`. Ausgaben liegen in `build/tests/`. Am 25.12.2026 haben auf 0.9.11 alle 28 Teile bestanden.

Nach einer Änderung reichen die betroffenen Teile. Vor einer Veröffentlichung alles, einschließlich `coop` und `coop-trip`.

| Teil | Prüft |
|---|---|
| `walk`, `reach` | Wege begehbar, alles Benutzbare erreichbar |
| `cold`, `fight`, `inv`, `chest`, `komfort` | Kälte, Kampf, Inventar, Truhen, Komfort (Welten, Sicherungen, Tasten) |
| `story`, `trip`, `rescue`, `see`, `dawn`, `ton` | Kapitel 1, Finale, Winter 2, 3, 4, Tonbänder |
| `foes`, `drop`, `leg`, `dog` | Gegner, Abwürfe und Lauerer, Legenden, Buran |
| `orte`, `mine`, `post`, `finds` | Orte, Bergwerk, Horchposten, Fundstellen |
| `skill`, `jobs`, `omen`, `rodel`, `foto` | Fertigkeiten, Aufträge und Händler, Zeichen und Chronik, Rodel, Fotomodus |
| `coop`, `coop-trip` | zwei verbundene Spieler, Finale zu zweit |

Neue Funktionen bekommen einen Testteil in `tests/solo.gd` und einen Eintrag in `SOLO` in `tests/alle.py`.

**Alte Spielstände:** `--part=old` und `--part=old3` prüfen Stände aus 0.2 und 0.3. Die Dateien dazu liegen nicht im Repository. Für eine eigene Probe mit der letzten veröffentlichten Version eine Welt anlegen und mit der neuen laden.

**Balancing mit Bot messen:** Befehle in [README.md](../../README.md) (`bal`, `eco`, `hafen`, `pass`, `saenger`, `ringkampf`).

**Bilder ansehen** (braucht eine Grafikausgabe, unter Linux ohne Bildschirm `xvfb-run`): Ordner `/tmp/r` anlegen, dann zum Beispiel `godot --path . -- --host --test=shots --shots=hut,forest,night --nospawn --profile=bild`. Die Namen stehen oben in `tests/shots.gd`. Der Zielordner steht fest in `shots.gd`, `look.gd` und `menu.gd`, unter Windows dort anpassen. Menü: `--test=menu`.

## Veröffentlichen
1. Tests bestanden, Doku aktualisiert (siehe [AGENTS.md](../../AGENTS.md)).
2. `config/version` in `project.godot` erhöhen. Verglichen wird Zahl für Zahl, 0.9.12 ist höher als 0.9.9.
3. Auf `main` bringen. **Der Text des letzten Commits wird zum Versionstext**, den die Spieler lesen: erste Zeile „Frostgrenze 0.9.12: Titel“, dann eine Leerzeile und verständliche Stichpunkte. Bei einem Pull Request deshalb „Squash and merge“ mit diesem Text wählen, sonst steht dort nur „Merge pull request“.
4. GitHub Actions baut unter Windows, testet Update und Koop und veröffentlicht (etwa 3 bis 6 Minuten). Unter [Actions](https://github.com/frankerysalto30/frostgrenze/actions) nachsehen, ob der Lauf grün ist und die Version unter [Releases](https://github.com/frankerysalto30/frostgrenze/releases) steht. Erst dann gilt sie als online.
5. Beim nächsten Start holt sich jedes Spiel die neue Version.

Ein Wechsel der Godot-Version bedeutet, dass alle Spieler die ZIP einmal neu laden müssen. Das vorher mit der Projektleitung absprechen.

## Code-Stil
GDScript mit Typen, dicht geschrieben, oft mehrere Anweisungen je Zeile, Tabs. Kommentare deutsch, im Code meist ohne Umlaute. Neue Logik möglichst in eigene Dateien, bestehende Dateien nicht umformatieren.
