#!/bin/bash
# Double-cliquez sur ce fichier dans le Finder : il crée (ou met à jour) l'app correspondant
# au dernier config.json de vos Téléchargements, dans le dossier « applications », puis l'ouvre dans Xcode.
cd "$(dirname "$0")"
./outils/nouvelle-app.sh || true
echo
read -n 1 -s -r -p "Appuyez sur une touche pour fermer cette fenêtre…"
echo
