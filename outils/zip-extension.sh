#!/usr/bin/env bash
# Crée dist/machina-flux.zip, prêt à téléverser dans WordPress (Extensions > Ajouter > Téléverser).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
rm -f dist/machina-flux.zip
(cd wordpress && zip -qr ../dist/machina-flux.zip machina-flux -x 'machina-flux/.gitignore' -x '*.DS_Store')
echo "Créé : dist/machina-flux.zip"
