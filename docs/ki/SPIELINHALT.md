# Spielinhalt

Was im Spiel ist und wie es zusammenhängt. Bedienung und Spielregeln aus Sicht der Spieler: [ANLEITUNG.txt](../../ANLEITUNG.txt). **Enthält alle Auflösungen.**

## Der Kern
Ein Ton aus dem Eis holt die Menschen: Wer ihn hört, geht hinaus und wird zum Erfrorenen. Wölfe hören ihn nicht. Dr. Lind hat den See angebohrt und ihn damit geweckt. Der letzte Eisbrecher, die NORDSTERN, wartet im Hafen Kaltenfjord hinter dem Pass. Erzählt wird kurz und in der Welt: Funk, Zettel, Tonbänder, Orte.

## Die Winter
Nach jeder Abfahrt beginnt der nächste Winter mit derselben Basis, kälter und mit mehr Gegnern. Ab dem fünften Winter wiederholen sich die Kapitel 2, 3 und 4 reihum (`winter % 3`, gezählt ab 0).

| Winter | Datei | Ablauf |
|---|---|---|
| 1 Der letzte Eisbrecher | `story.gd` | Funkgerät in der Hütte, Relaisstation 7 einschalten, Pistenraupe reparieren: Batterie, Einspritzpumpe (Tresor im Militärlager, Code über Kennwörter und die Kodetafel in der Fischerhütte, bewacht von einem Koloss), Laufkette (zugefrorenes Silo, drei Feuerschalen gleichzeitig), drei Kanister Diesel an drei Schlitten |
| 2 Stimmen im Schnee | `rescue.gd` | Drei Verschollene (Marta, Karl, Ilse) mit dem Peilgerät orten, versorgen, zur Hütte führen. Sie bringen morgens Geschenke |
| 3 Was im See singt | `heart.gd` | Sprengladung ins Bohrloch, zwei Minuten halten, Endgegner „Der Sänger“. Lockboje oder Kapellenglocke brechen seinen Panzer. Danach halbe Nachtwellen |
| 4 Die Heimkehrer | `dawn.gd` | Schalltrichter vom Flugzeugwrack zum Steinkreis tragen, Tonfolge nachspielen, drei Minuten den Gegenton halten. Heimkehrer befreien statt erschießen |

**Finale jedes Winters** (`trip.gd`, `passage.gd`): Raupe fahren, Baumsperre, eingefrorener Motor auf der Passhöhe, Lawine, Hafentor, Kai halten, Leinen lösen, ablegen.

**Nebenspur „Der Ton“** (`tapes.gd`): vier Tonbänder an Flugzeugwrack, Sägewerk, Kapelle und Wachturm. Belohnung ist die Lockboje.

## Gegner (`Enemy.KINDS`)
| Kennung | Name | Besonderheit |
|---|---|---|
| `husk` | Erfrorener | Standardgegner, Kopftreffer lohnen |
| `wolf` | Wolf | umkreist im Rudel, meidet Feuer |
| `howler` | Heuler | hält Abstand, Schrei nimmt Wärme, Wände schützen |
| `brute` | Koloss | Eispanzer, Feuer taut ihn |
| `lurk` | Lauerer | ab Tag 3, vergraben, Rennen weckt ihn |
| `singer` | Der Sänger | Endgegner Winter 3 |
| `heim` | Heimkehrer | friedlich, Winter 4 |
| `king`, `stag`, `digger` | Der Graue König, Eishirsch, Gräber | Legenden ab Tag 4, `legend.gd`. Trophäen wirken dauerhaft |
| `ren` | Rentier | Wild, flieht |

Nachtwellen kommen angekündigt aus einer Richtung (`World._wave`). Besondere Nächte ab Tag 3: Wolfsnacht, Nebelnacht, Eisnacht, große Jagd (`nights.gd`).

## Orte im Tal (x, z)
Das Tal reicht etwa von -256 bis 256. Die Orte aus `WANT` werden bei Bedarf leicht verschoben, damit sie eben stehen.

| Ort | Lage | Ort | Lage |
|---|---|---|---|
| Jagdhütte (Start) | 0, 20 | Militärlager | -78, -98 |
| Relaisstation 7 | 112, -88 | Alter Hof mit Silo | 96, 92 |
| See (Mitte), Bohrloch | -95, 40 und -98, 38 | Fischerhütte | -36, 64 |
| Wachturm | -44, -8 | Sägewerk | 20, 128 |
| Flugzeugwrack | 48, -134 | Kapelle mit Gruft | -100, 118 |
| Bergwerk (unten bei y = -70) | -10, 150 | Linienbus | 52, 75 |
| Hochsitz | 78, -18 | Steinkreis | 12, -62 |
| Horchposten (unten bei y = -70) | 126, 30 | Dieselschlitten | -134, -24; -24, -138; 146, 16 |

## Rätsel
Relaisstation 7 (zwei Kurbeln, Lampenmuster ansagen), Tresorcode, Silo, Kerzen in der Kapelle, Sprengung im Bergwerk, Horchposten (Verbraucher und Welle abstimmen, für zwei), Steinkreis. Jedes Koop-Rätsel ist auch allein mit mehr Zeit lösbar.

## Was lange motiviert
- **Tägliche Funkaufträge** mit Marken und fünf Rängen, Händler Juri alle drei Tage (`jobs.gd`)
- **Sieben Fertigkeiten** bis Stufe 10 je Spieler (`skills.gd`)
- **Zeichen des Winters:** eine von drei Eigenheiten je Winter, zehn insgesamt (`omen.gd`)
- **Chronik:** 35 Errungenschaften (`chron.gd`)
- **Fundstellen:** acht Arten, drei neue jeden Morgen (`finds.gd`), Versorgungsabwürfe alle zwei Tage (`drop.gd`)
- **Buran**, der Schlittenhund, ab Tag 2 am ersten Dieselschlitten (`dog.gd`)
- **Legenden, Rodel, Schneebälle, Fotomodus**
- Marken, Ausrüstung, Hund, Trophäen, Fertigkeiten und Chronik überstehen den Winterwechsel.

## Werte zum Einordnen
- Startkleidung: im Freien nach etwa 10 Minuten gefährlich, im Sturm nach etwa 5. Beste Kleidung hält dreimal so lange.
- Ein Holz: Lagerfeuer 2,5 Minuten, Ofen 4, Fackel 10.
- Schwierigkeiten in `World.LV`: Leicht (Gegner ×0,7, kein Verlust), Normal (halbe Vorräte im Beutel), Schwer (Gegner ×1,35, alles im Beutel), Eigene Regeln.
- Bot-Messung in 0.9: Ein schwacher Bot überstand an Tag 6 auf Leicht beide Testnächte, auf Normal eine, auf Schwer keine.
