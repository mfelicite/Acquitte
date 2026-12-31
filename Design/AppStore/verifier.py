#!/usr/bin/env python3
"""Contrôle les longueurs des textes de FICHE.md et VALIDATION.md."""
import re
from pathlib import Path

here = Path(__file__).parent
sheet = (here / "FICHE.md").read_text()
notes = (here / "VALIDATION.md").read_text()


def row(name, column=1):
    line = next(l for l in sheet.splitlines() if l.startswith(f"| {name} |"))
    return line.split("|")[column + 1].strip()


def block(title, text=sheet):
    return re.search(rf"## {title}.*?```\n(.*?)\n```", text, re.S).group(1)


checks = [
    ("Nom", row("Nom"), 30), ("Sous-titre", row("Sous-titre"), 30), ("Mots-clés", block("Mots-clés"), 100),
    ("Texte promotionnel", block("Texte promotionnel"), 170), ("Description", block("Description"), 4000),
    ("Abonnement, nom", row("Nom affiché"), 30), ("Achat unique, nom", row("Nom affiché", 2), 30),
    ("Abonnement, description", next(l for l in sheet.splitlines() if l.startswith("| Description |")).split("|")[2].strip(), 45),
    ("Achat unique, description", next(l for l in sheet.splitlines() if l.startswith("| Description |")).split("|")[3].strip(), 45),
    ("Notes", re.search(r"```\n(.*?)\n```", notes, re.S).group(1), 4000),
]
for name, text, limit in checks:
    print(f"{'OK      ' if len(text) <= limit else 'TROP LONG'} {name} : {len(text)} / {limit}")
