#!/usr/bin/env python3
"""Prueft, ob die Uebergabe-Dokumente zum Code passen. Aufruf: python3 tools/doku_pruefen.py [Vergleichsstand]

Ohne Angabe wird mit origin/main verglichen, noch nicht Committetes zaehlt mit.
"""
import os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PFLICHT = ["AGENTS.md", "CLAUDE.md", "GEMINI.md", "docs/ki/STAND.md", "docs/ki/ENTSCHEIDUNGEN.md", "docs/ki/VERLAUF.md", "docs/ki/TECHNIK.md", "docs/ki/SPIELINHALT.md"]
CODE = ("scripts/", "scenes/", "shaders/", "assets/", "tests/", "tools/", ".github/workflows/", "project.godot", "export_presets.cfg")

def git(*a):
    r = subprocess.run(["git", "-C", ROOT, "-c", "core.quotepath=off", *a], capture_output=True, text=True, encoding="utf-8")
    return r.stdout if r.returncode == 0 else None

def lies(p):
    with open(os.path.join(ROOT, p), encoding="utf-8") as f: return f.read()

def main():
    fehler = [f"{p} fehlt" for p in PFLICHT if not os.path.exists(os.path.join(ROOT, p))]
    if not fehler:
        v = re.search(r'^config/version="(.+)"', lies("project.godot"), re.M).group(1)
        verlauf = re.sub(r"```.*?```", "", lies("docs/ki/VERLAUF.md"), flags=re.S)  # ohne die Vorlage
        if not re.search(rf"^## {re.escape(v)}(:|\s|$)", verlauf, re.M): fehler.append(f"docs/ki/VERLAUF.md hat keinen Eintrag „## {v}: …“")
        m = re.search(r"\*\*Version online:\*\*\s*(\S+)", lies("docs/ki/STAND.md"))
        if not m or m.group(1) != v: fehler.append(f"docs/ki/STAND.md nennt nicht {v} als „Version online“")
        for p in PFLICHT + ["README.md", "tools/README.md", "docs/ki/STARTNACHRICHT.md", "docs/ki/VERGLEICH.md"]:
            for ziel in re.findall(r"\]\(([^)#]+)", lies(p)):
                if "://" not in ziel and not os.path.exists(os.path.join(ROOT, os.path.dirname(p), ziel)): fehler.append(f"{p}: Verweis auf {ziel} geht ins Leere")
        start = sys.argv[1] if len(sys.argv) > 1 else "origin/main"
        basis = git("merge-base", start, "HEAD")
        if basis is None: print(f"Hinweis: Vergleich mit {start} nicht möglich, Änderungen werden nicht geprüft.")
        else:
            neu = set((git("diff", "--name-only", basis.strip()) or "").split("\n")) | set((git("ls-files", "-o", "--exclude-standard") or "").split("\n"))
            code = sorted(n for n in neu if n.startswith(CODE))
            for p in ("docs/ki/VERLAUF.md", "docs/ki/STAND.md"):
                if code and p not in neu: fehler.append(f"{len(code)} Dateien geändert ({', '.join(code[:3])} …), aber {p} nicht aktualisiert")
    for f in fehler: print("FEHLT:", f)
    print("Was zu tun ist, steht in AGENTS.md unter „Am Ende jeder Sitzung“." if fehler else "Dokumentation passt zum Stand.")
    return 1 if fehler else 0

if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"): sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
