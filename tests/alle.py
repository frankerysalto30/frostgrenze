#!/usr/bin/env python3
"""Alle Spieltests ohne Bild, mehrere gleichzeitig. Braucht nur Python 3 und Godot 4.8.

  python3 tests/alle.py                  alles: Import, Tests allein, Tests zu zweit
  python3 tests/alle.py cold story coop  nur diese Teile
  --godot PFAD   Godot-Programm (sonst Umgebungsvariable GODOT oder "godot")
  --jobs N       wie viele Tests gleichzeitig (sonst halbe Kernzahl)
Ausgaben landen in build/tests/. Rueckgabe 0 heisst: alles bestanden.
"""
import argparse, os, re, shutil, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "tests")
SOLO = "walk reach cold fight inv story foes trip rescue ton see chest drop skill orte post jobs finds dog dawn omen leg rodel komfort foto mine".split()
COOP = ["coop", "coop-trip"]
LIMIT = 600  # Sekunden je Test

def start(godot, name, extra):
    log = open(os.path.join(OUT, name + ".log"), "w", encoding="utf-8")
    return subprocess.Popen([godot, "--headless", "--path", ROOT, "--"] + extra, stdout=log, stderr=subprocess.STDOUT), log

def finish(procs, begin):
    late = False
    for p, log in procs:
        try: p.wait(max(1, LIMIT - (time.time() - begin)))
        except subprocess.TimeoutExpired: late = True; p.kill(); p.wait()
        log.close()
    return late

def run(godot, name, port):
    t = time.time()
    if name in COOP:
        part = ["--part=trip"] if name == "coop-trip" else []
        logs = [name + "-host", name + "-gast"]; tag = name.replace("-", "")
        a = start(godot, logs[0], ["--host", "--test=coop", "--name=Anna", "--nospawn", f"--profile={tag}A", f"--port={port}"] + part)
        time.sleep(1)
        b = start(godot, logs[1], [f"--join=127.0.0.1:{port}", "--test=coop", "--name=Ben", f"--profile={tag}B"] + part)
        procs = [a, b]
    else:
        logs = [name]
        procs = [start(godot, name, ["--host", "--test=solo", f"--part={name}", "--nospawn", "--bot", f"--profile=so{name}", f"--port={port}"])]
    late = finish(procs, t); bad = []; done = True
    for l in logs:
        text = open(os.path.join(OUT, l + ".log"), encoding="utf-8", errors="replace").read()
        bad += [x for x in text.splitlines() if x.startswith("FAIL") or "SCRIPT ERROR" in x]
        results = re.findall(r"^RESULT.*fails=(\d+)", text, re.M)
        done = done and bool(results) and all(r == "0" for r in results)
    if late: bad.append(f"nach {LIMIT} s abgebrochen")
    if not done and not bad: bad.append("kein Ergebnis, siehe Ausgabe")
    print(f"{'FEHLER' if bad else 'ok    '} {name:10} {time.time()-t:4.0f} s  {'; '.join(bad[:3])}", flush=True)
    return not bad

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("teile", nargs="*"); ap.add_argument("--godot", default=os.environ.get("GODOT", "godot")); ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 2))
    a = ap.parse_args(); parts = a.teile or SOLO + COOP
    unknown = [p for p in parts if p not in SOLO + COOP]
    if unknown: sys.exit("Unbekannte Teile: %s\nMoeglich: %s" % (" ".join(unknown), " ".join(SOLO + COOP)))
    if not shutil.which(a.godot): sys.exit(f"Godot nicht gefunden: {a.godot}. Siehe docs/ki/TECHNIK.md, Abschnitt Einrichten.")
    os.makedirs(OUT, exist_ok=True); open(os.path.join(ROOT, "build", ".gdignore"), "a").close()
    with open(os.path.join(OUT, "import.log"), "w") as f:
        if subprocess.run([a.godot, "--headless", "--path", ROOT, "--import"], stdout=f, stderr=subprocess.STDOUT).returncode: sys.exit("Import fehlgeschlagen, siehe build/tests/import.log")
    with ThreadPoolExecutor(a.jobs) as ex: good = list(ex.map(lambda x: run(a.godot, x[1], 24600 + x[0]), enumerate(parts)))
    print(f"{sum(good)} von {len(good)} Teilen bestanden"); sys.exit(0 if all(good) else 1)

if __name__ == "__main__": main()
