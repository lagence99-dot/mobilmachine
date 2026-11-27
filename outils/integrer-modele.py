#!/usr/bin/env python3
"""Intègre l'app modèle (dossier app-ios) dans Machina Studio.

Le bouton « Générer l'application » du Studio s'en sert quand le navigateur ne peut pas lire
le dossier mobilmachine (Safari, page claude.ai) : il produit alors un zip de l'app complète.
À relancer après chaque modification de app-ios :

    python3 outils/integrer-modele.py                 (met à jour studio/MachinaStudio.html)
    python3 outils/integrer-modele.py autre/fichier.html
"""
import base64, datetime, json, pathlib, re, sys

racine = pathlib.Path(__file__).resolve().parent.parent
modele = racine / "app-ios"
cible = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else racine / "studio" / "MachinaStudio.html"

fichiers = {}
for f in sorted(modele.rglob("*")):
    if not f.is_file() or f.name == ".DS_Store" or "xcuserdata" in f.parts:
        continue
    chemin = f.relative_to(modele).as_posix()
    data = f.read_bytes()
    try:
        fichiers[chemin] = data.decode("utf-8") if f.suffix != ".png" else None
    except UnicodeDecodeError:
        fichiers[chemin] = None
    if fichiers[chemin] is None:
        fichiers[chemin] = "base64:" + base64.b64encode(data).decode("ascii")

bloc = json.dumps({"genereLe": datetime.date.today().isoformat(), "files": fichiers}, ensure_ascii=False)
bloc = bloc.replace("</", "<\\/")  # rien ne doit fermer la balise <script> par erreur

html = cible.read_text(encoding="utf-8")
motif = re.compile(r'(<script type="application/json" id="machina-modele">)[\s\S]*?(</script>)')
if not motif.search(html):
    sys.exit("Balise <script id=\"machina-modele\"> introuvable dans " + str(cible))
html = motif.sub(lambda m: m.group(1) + bloc + m.group(2), html, count=1)
cible.write_text(html, encoding="utf-8")
print(f"App modèle intégrée : {len(fichiers)} fichiers, {len(bloc) // 1024} Ko → {cible}")
