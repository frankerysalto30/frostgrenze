# Verlauf

Was wann von wem gemacht wurde, das Neueste oben. Jedes Modell legt am Ende seiner Sitzung einen Eintrag an. Alte Einträge bleiben, wie sie sind. Zu jeder veröffentlichten Version gehört eine Überschrift, die mit der Versionsnummer beginnt.

## Vorlage
```
## 0.9.12: Kurzer Titel            (oder „Ohne Version: Kurzer Titel“)
**Datum:** 01.01.2027 · **Modell:** Name und Version des Modells · **Zweig/Commit:** main, abc1234
- **Auftrag:** Was die Projektleitung wollte, in einem Satz.
- **Gemacht:** Was sich im Spiel oder im Repository geändert hat, mit den wichtigsten Dateien.
- **Entschieden:** Eigene Entscheidungen und warum. Was verworfen wurde.
- **Geprüft:** Welche Tests liefen und mit welchem Ergebnis. Was ungeprüft blieb.
- **Offen:** Was das nächste Modell wissen oder tun muss.
```

---

## Ohne Version: Übergabe zwischen KI-Modellen
**Datum:** 25.12.2026 · **Modell:** Claude Opus 5.6
- **Auftrag:** Das Repository so ergänzen, dass jedes KI-Modell weiterarbeiten kann, alles Bisherige kennt und seinen Fortschritt dokumentiert.
- **Gemacht:** `AGENTS.md` als gemeinsamer Einstieg, `CLAUDE.md`, `GEMINI.md` und `.github/copilot-instructions.md` verweisen darauf. `docs/ki/` mit Stand, Entscheidungen, Technik, Spielinhalt, Vergleich, Verlauf und Startnachricht. `tests/alle.py` führt alle Tests aus. `tools/doku_pruefen.py` und der Ablauf `doku.yml` prüfen, ob dokumentiert wurde. Blender-Skripte für Figuren, Waffen und Gegenstände ergänzt, die bisher fehlten, und Pfade auf das Repository umgestellt. Die überholten `fp1.py` und `fp2.py` entfernt, sie hätten alte Waffenmodelle erzeugt.
- **Entschieden:** Am Spiel selbst wurde nichts geändert, daher keine neue Version. Das Repository ist öffentlich, deshalb stehen Entscheidungen hier zusammengefasst und nicht als Gesprächsprotokoll.
- **Geprüft:** Alle 28 Testteile auf dem Stand von 0.9.11 bestanden (Linux, ohne Bild). `outfit.py`, `props.py`, `fp10.py`, `fp11.py`, `phtex.py` und `tex.py` laufen durch, die ersten vier erzeugen dieselben Modelle wie im Spiel, bis auf kleine Abweichungen beim Vereinfachen. `sfx.py` erzeugt exakt die vorhandenen Geräusche, `wolf.py` und `icons.py` (nur `axe`) laufen durch. `human.py` wurde nicht ausgeführt, dafür fehlt die Vorlage. Die Bild-Tests (`shots`) ließen sich in dieser Umgebung nicht starten, weil keine passende Grafikausgabe vorhanden war.
- **Offen:** siehe [STAND.md](STAND.md).

## 0.9.11: Fotomodus
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Fotomodus mit P (`photo.gd`): freie Kamera, sechs Farbstimmungen, sieben Haltungen, Unschärfe, Hilfsgitter. Automatische Auflösung bei Rucklern (`Game.dyn_next`, Einstellung `cfg.dyn`).
- **Geprüft:** Windows-Test bei GitHub. Automatische Auflösung auf echter Grafikkarte ungeprüft.
- **Offen:** Fahrzeuge und Wracks neu bauen, nur geplant.

## 0.9.10: Jagd auf Legenden
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Drei legendäre Tiere mit Spurensuche und dauerhaften Trophäen (`legend.gd`), Rodel (`sled.gd`), Schneebälle (`thrown.gd`), sechs Errungenschaften. Gruft, Bergwerk und Horchposten zählen jetzt für die Chronik, auch nachträglich.
- **Offen:** Schwierigkeit der Legenden hat kein Mensch geprüft.

## 0.9.9: Einstellungen, eigene Regeln und Fundstellen
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Acht Arten täglicher Fundstellen (`finds.gd`), eigene Regeln je Welt (`Settings.RULES`, `World.rules`), über 20 neue Einstellungen, Geräusche als Text.
- **Geprüft:** Der Hundetest war zufällig rot, weil Buran sofort nach dem Füttern graben kann. Ursache lag im Test und ist behoben.

## 0.9.8: Die Heimkehrer
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Vierter Winter (`dawn.gd`), Zeichen des Winters (`omen.gd`), Chronik mit Errungenschaften (`chron.gd`).

## 0.9.7: Neue Waffen, Figuren und Ausrüstung
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Gewehr und Äxte nach Vorlagen von Poly Haven mit sichtbarem Verschluss, Magazinwechsel und Zielfernrohr (`arms.gd`), dicke Winterkleidung (`human.gd`), über 40 gescannte Gegenstände (`Geo.prop`), Händler Juri mit eigenem Aussehen, weniger Flimmern in der Ferne.

## 0.9.6: Aufträge, Juri, Buran und besondere Nächte
**Datum:** 25.12.2026 · **Modell:** Claude
- **Gemacht:** Tägliche Funkaufträge mit Marken und Rängen, Händler (`jobs.gd`), Schlittenhund (`dog.gd`), Wolfs-, Nebel-, Eisnacht und große Jagd (`nights.gd`).

## 0.9.4: Fertigkeiten und Horchposten
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Sieben Fertigkeiten, die durch Benutzen steigen (`skills.gd`). Bunker mit Rätsel für zwei (`post.gd`), sagt danach die Richtung der Nachtwelle voraus.
- 0.9.3 und 0.9.5 wurden nie veröffentlicht, die Nummern waren nur vorgemerkt.

## 0.9.2: Versorgungsabwürfe und Lauerer
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Abwurf alle zwei Tage ab Tag 2 und der vergrabene Gegner ab Tag 3 (`drop.gd`).

## 0.9.1: Schwierigkeit auch in der Geschichte
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Schwierigkeit gilt auch für Pass, Hafen und Bohrloch (`Trip.sized()`). Umbelegte Tasten erscheinen in allen Texten (`Game.txt()`).

## 0.9: Unter Tage
**Datum:** 24.12.2026 · **Modell:** Claude
- **Auftrag:** Viele Komfortfunktionen, Balancing mit Bots, mehr Grafik und Welt.
- **Gemacht:** Bergwerk (`mine.gd`), Linienbus, Hochsitz, Steinkreis, Wegweiser. Vier Welten mit je fünf Sicherungen, beschädigte Stände werden nicht mehr überschrieben. Leicht, Normal, Schwer. Baumenü mit Bildern (`parts.gd`), Rücknahme, Auffüllen, Fächer sperren, Tasten umbelegen, Pause beim Alleinspielen, Chat, Kartennotizen, Tipps.
- **Geprüft:** Bot an Tag 6: Leicht beide Testnächte überstanden, Normal eine, Schwer keine.

## 0.8.2: Was im See singt
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Dritter Winter mit Bohrloch und Endgegner „Der Sänger“ (`heart.gd`). Fehler behoben: Getauter Koloss nimmt jetzt auch von Mitspielern vollen Schaden.

## 0.8.1: Der Ton im Eis
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Vier Tonbänder und Lockboje (`tapes.gd`). Hafentor allein leichter, Hafen zu zweit schwerer.

## 0.8: Stimmen im Schnee
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Zweiter Winter mit Peilgerät und drei Verschollenen (`rescue.gd`), dichtere Hafenwellen.

## 0.7: Das Tal wird größer
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Wachturm, Sägewerk, Flugzeugwrack, Kapelle (`orte.gd`), Karte (`karte.gd`), Rentiere, Eisangeln, Thermoskanne, Fernglas, sechs Bauteile, Ausbessern, Bergkette.
- **Geprüft:** Nachtwellen repariert, viele Gegner hatten sich verlaufen. Die Nächte sind dadurch deutlich schwerer.

## 0.6: Über den Pass
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Finale mit fahrbarer Raupe, Pass, Hafen, Schiff und nächstem Winter (`trip.gd`, `passage.gd`). Verbindungen reißen beim Laden seltener ab.

## 0.5: Der letzte Eisbrecher
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Geschichte bis zur reparierten Raupe, Tagebuch, Wolf, Heuler, Koloss, Fangeisen, Bett, Brandflaschen, Leuchtfackeln, bessere Waffen, Fleisch braten.

## 0.4: Neue Optik, Truhen-Komfort und fairere Regeln
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Himmel, Licht, Nordlicht, Fußspuren. Truhen sortieren, beschriften, Einlagern mit V, Bauen aus nahen Truhen. Beutel am Todesort. Holz brennt doppelt so lange. Kisten und Bäume füllen sich nach.

## 0.3: Inventar und ruhigere Geräusche
**Datum:** 24.12.2026 · **Modell:** Claude
- **Auftrag:** Geräusche waren zu laut und zu schrill, das Inventar fehlte.
- **Gemacht:** Inventarfenster, Schnellleiste, Kisten als Fenster (`bag.gd`, `inv_ui.gd`), alle Geräusche gedämpft (`tools/sfx.py`).
- **Geprüft:** Von der Projektleitung gehört: „passt fürs Erste“.

## 0.2: Koop-Prototyp mit automatischem Update
**Datum:** 24.12.2026 · **Modell:** Claude
- **Gemacht:** Erster Stand auf GitHub: Hütte, Lager, Hof, See, Relaisstation 7, Körpertemperatur, Kleidung, Feuer, elf Bauteile, Gewehr, Axt, ein Gegner, Koop. Update beim Spielstart (`start.gd`), Bau und Test unter Windows durch GitHub.
- **Geprüft:** Läuft auf dem Rechner der Projektleitung.
- Version 0.1 war ein Vorläufer ohne Updates und liegt nicht im Repository.
