# Werkzeuge

Damit wurden Modelle, Texturen, Bilder und Geräusche erzeugt. Zum Spielen und Programmieren braucht man sie nicht, alle Ergebnisse liegen in `assets/`.

**Einrichten:** `pip install bpy numpy scipy pillow scikit-image`. Geprüft mit bpy 5.3 und Python 3.13. Skripte mit Blender laufen als `python3 tools/name.py` oder `blender -b -P tools/name.py`.

Heruntergeladene Vorlagen und Vorschaubilder landen in `tools/quellen/` (nicht im Repository, anderer Ort über die Umgebungsvariable `FG_QUELLEN`). Vorschaubilder brauchen unter Linux `libegl1`, die Modelle werden vorher schon gespeichert.

| Skript | Erzeugt | Aufruf |
|---|---|---|
| `polyhaven_get.py` | lädt CC0-Modelle nach `tools/quellen/ph` | `python3 tools/polyhaven_get.py 1k hatchet wooden_axe_03` |
| `human.py` | `human.blend`: Grundfigur. Braucht die Quaternius-Figur aus `shooter-asset-library` (siehe LIZENZEN.txt) in `tools/quellen/`. Nur nötig, wenn sich die Grundfigur ändert | `python3 tools/human.py` |
| `outfit.py` | Winterkleidung, `assets/models/human.glb` und `tools/human2.blend` (Zwischenstand, nicht im Repository) | `python3 tools/outfit.py` |
| `fpv.py` | Hilfsfunktionen für Arme und Hände, wird von `fp10.py` und `fp11.py` geladen | |
| `fp10.py` | Gewehr mit Armen: `fp_rifle.glb`, `rifle.glb`. Vorher `outfit.py` und Modell `bolt_action_rifle_7_62` | `python3 tools/fp10.py` |
| `fp11.py` | Äxte mit Armen: `fp_axe.glb`, `axe.glb`. Vorher `outfit.py` und Modelle `hatchet`, `wooden_axe_03` | `python3 tools/fp11.py` |
| `props.py` | gescannte Gegenstände: `props.glb`. Vorher alle Modelle aus der Liste `S` im Skript laden | `python3 tools/props.py` |
| `phtex.py` | Texturen dazu nach `assets/ph` | `python3 tools/phtex.py 512 hatchet` |
| `wolf.py` | `wolf.glb`, mit `ren` das Rentier `ren.glb` | `python3 tools/wolf.py . [ren]` |
| `icons.py` | Bilder der Gegenstände. Bauteile: Test `icons` | `blender -b -P tools/icons.py -- . [Namen]` |
| `tex.py` | Zweige, Gras, Frost, Rauch in `assets/tex` | `python3 tools/tex.py` |
| `sfx.py` | alle Geräusche. Obergrenzen gegen schrille Töne stehen in `CUT`, sanft lassen | `python3 tools/sfx.py .` |
| `doku_pruefen.py` | prüft, ob die Dokumente in `docs/ki` zum Stand passen | `python3 tools/doku_pruefen.py` |

Neue Gegenstände: Modell laden, Zeile in `S` in `props.py`, Texturen mit `phtex.py`, danach in Godot importieren und mit `Geo.prop("name", …)` setzen. Quelle in `LIZENZEN.txt` ergänzen.
