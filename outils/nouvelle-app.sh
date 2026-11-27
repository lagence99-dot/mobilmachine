#!/bin/bash
# Crée une app à partir de l'app modèle, avec votre config.json, puis l'ouvre dans Xcode.
#
#   mobilmachine/
#   ├── app-ios/                 ← l'app modèle (ne pas modifier : c'est la base)
#   └── applications/
#       ├── secrets-de-maquillage/   ← une copie complète par app
#       │   ├── Machina.xcodeproj    ← à ouvrir dans Xcode
#       │   └── Machina/config.json  ← votre configuration
#       └── balades-moto/
#
# Utilisation (sur Mac) :
#   ./outils/nouvelle-app.sh                    → prend le config*.json le plus récent de Téléchargements
#   ./outils/nouvelle-app.sh chemin/config.json → prend ce fichier
#
# Si l'app existe déjà (même nom), elle est mise à jour : nouvelle configuration et code de
# l'app modèle à jour, en gardant vos réglages Xcode (Team, signature) et votre icône.
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
MODELE="$BASE/app-ios"
APPS="$BASE/applications"

# 1. Le fichier de configuration
if [ $# -ge 1 ]; then
  SRC="$1"
else
  SRC="$(ls -t "$HOME"/Downloads/config*.json 2>/dev/null | head -n 1 || true)"
fi
if [ -z "${SRC:-}" ] || [ ! -f "$SRC" ]; then
  echo "Aucun config.json trouvé dans Téléchargements."
  echo "Exportez-le depuis Machina Studio : étape 5 > Télécharger config.json."
  exit 1
fi
if [ "$(plutil -extract format raw -o - "$SRC" 2>/dev/null || true)" != "machina-config" ]; then
  echo "Ce fichier n'est pas un config.json de Machina Studio : $SRC"
  exit 1
fi
echo "Configuration : $SRC"

# 2. Nom de l'app → nom du dossier (« Secrets de maquillage » → secrets-de-maquillage)
NOM="$(plutil -extract app.nom raw -o - "$SRC" 2>/dev/null || echo "Mon app")"
ID="$(plutil -extract app.identifiant raw -o - "$SRC" 2>/dev/null || echo "")"
DOSSIER="$(printf '%s' "$NOM" | perl -CS -MUnicode::Normalize -e '$_ = NFD(join("", <STDIN>)); s/\pM//g; $_ = lc; s/[^a-z0-9]+/-/g; s/^-+|-+$//g; print')"
[ -n "$DOSSIER" ] || DOSSIER="mon-app"
CIBLE="$APPS/$DOSSIER"
mkdir -p "$APPS"

# 3. Copie de l'app modèle (ou mise à jour)
if [ -d "$CIBLE/Machina.xcodeproj" ]; then
  echo "L'app « $NOM » existe déjà : mise à jour de la configuration et du code."
  echo "Vos réglages Xcode (Team, signature) et votre icône sont conservés."
  ( cd "$MODELE" && find . -type f ! -path './Machina.xcodeproj/*' ! -path './Machina/Assets.xcassets/*' ! -name 'config.json' -print0 ) |
    while IFS= read -r -d '' f; do
      mkdir -p "$CIBLE/$(dirname "$f")"
      cp "$MODELE/$f" "$CIBLE/$f"
    done
else
  echo "Nouvelle app « $NOM »."
  mkdir -p "$CIBLE"
  cp -R "$MODELE/." "$CIBLE/"
fi

# 4. La configuration au bon endroit
cp "$SRC" "$CIBLE/Machina/config.json"

# 5. Nom affiché sous l'icône et identifiant de l'app, dans le projet Xcode
PBX="$CIBLE/Machina.xcodeproj/project.pbxproj"
NOM_PBX="${NOM//\"/\\\"}" perl -pi -e 's/(INFOPLIST_KEY_CFBundleDisplayName = ")[^"]*(";)/$1$ENV{NOM_PBX}$2/g' "$PBX"
if [[ "$ID" =~ ^[A-Za-z0-9.-]+$ ]]; then
  ID="$ID" perl -pi -e 's/(PRODUCT_BUNDLE_IDENTIFIER = )[^;]+;/$1$ENV{ID};/g' "$PBX"
fi

echo
echo "✓ App prête : applications/$DOSSIER"
echo "  Nom : $NOM"
[ -n "$ID" ] && echo "  Identifiant : $ID"
echo "Ouverture dans Xcode…"
open "$CIBLE/Machina.xcodeproj"
