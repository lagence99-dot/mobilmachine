#!/bin/bash
# Prépare l'app iPhone avec votre configuration Machina Studio, puis ouvre le projet dans Xcode.
# À lancer sur votre Mac, depuis le dossier du projet :
#   ./outils/preparer-app-ios.sh                      (prend ~/Downloads/config.json)
#   ./outils/preparer-app-ios.sh chemin/vers/config.json
set -euo pipefail
cd "$(dirname "$0")/.."

SRC="${1:-$HOME/Downloads/config.json}"
PBX="app-ios/Machina.xcodeproj/project.pbxproj"

if [ ! -f "$SRC" ]; then
  echo "Fichier introuvable : $SRC"
  echo "Exportez-le depuis Machina Studio (étape 5 > Télécharger config.json)."
  exit 1
fi
if [ "$(plutil -extract format raw -o - "$SRC" 2>/dev/null || true)" != "machina-config" ]; then
  echo "Ce fichier n'est pas un config.json de Machina Studio : $SRC"
  exit 1
fi

cp "$SRC" app-ios/Machina/config.json
echo "✓ config.json copié dans l'app"

# Nom affiché sous l'icône
NOM=$(plutil -extract app.nom raw -o - "$SRC" 2>/dev/null || echo "")
if [ -n "$NOM" ]; then
  NOM="${NOM//\"/\\\"}" perl -pi -e 's/(INFOPLIST_KEY_CFBundleDisplayName = ")[^"]*(";)/$1$ENV{NOM}$2/g' "$PBX"
  echo "✓ Nom de l'app : $NOM"
fi

# Identifiant (bundle ID) : lettres, chiffres, points et tirets uniquement
ID=$(plutil -extract app.identifiant raw -o - "$SRC" 2>/dev/null || echo "")
if [[ "$ID" =~ ^[A-Za-z0-9.-]+$ ]]; then
  ID="$ID" perl -pi -e 's/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]+;/$1$ENV{ID};/g' "$PBX"
  echo "✓ Identifiant : $ID"
fi

echo "Ouverture du projet dans Xcode…"
open app-ios/Machina.xcodeproj
