# Machina

La nouvelle version de **LaMachina**, un générateur d'applications iPhone et Android créé en 2013 et reconstruit en 2026 selon les règles actuelles d'Apple et de Google.

| Dossier | Contenu |
|---|---|
| `studio/MachinaStudio.html` | **Machina Studio**, le configurateur : identité, navigation, écrans, style Magazine, aperçu iPhone/Android interactif, export de `config.json`. |
| `wordpress/machina-flux/` | **Machina Flux**, l'extension WordPress qui fournit articles, pages, catégories et vidéos YouTube en JSON pour l'app. |
| `app-ios/` | **App modèle iPhone** : projet Xcode (Swift/SwiftUI) qui lit `config.json`. Mode d'emploi dans `app-ios/LISEZMOI.md`. |
| `applications/` | Vos apps, une par dossier, créées par « Nouvelle app.command » (non sauvegardées sur GitHub). |
| `docs/config-exemple.json` | Un exemple de fichier de configuration produit par le Studio. |
| `archive/LaMachina-2013.zip` | Le générateur macOS d'origine (2013), conservé pour référence. |
| `CLAUDE.md` | La mémoire du projet : historique, décisions, état d'avancement, prochaine étape. |

## Utiliser Machina Studio

1. Téléchargez `studio/MachinaStudio.html` et ouvrez-le en double-cliquant, dans Safari ou Chrome sur Mac.
2. Suivez les 5 étapes : **Identité**, **Navigation**, **Écrans**, **Vérification** (puis « Valider l'application »), **Publication**. L'aperçu à droite charge vos vrais contenus.
3. À l'étape **Publication** :
   - **Version HTML consultable** : un fichier `.html` de l'app, à envoyer ou à mettre en ligne pour la faire essayer ;
   - **`config.json`** : le fichier que lira l'app modèle iPhone et Android ;
   - la procédure pour créer l'**IPA** avec Xcode (quand l'app modèle sera prête).

Le fichier doit être ouvert **depuis l'ordinateur** pour que l'aperçu charge les flux, les pages web et les vidéos.

## Installer Machina Flux sur WordPress

1. Créez le zip : `./outils/zip-extension.sh` (il est écrit dans `dist/machina-flux.zip`).
2. Dans WordPress : **Extensions > Ajouter > Téléverser une extension**, puis activez-la.
3. Le menu **Machina** liste les adresses de flux à copier dans le Studio.

Prérequis : PHP 7.4 ou plus, WordPress 6.0 ou plus, site en HTTPS.

## L'app iPhone

Dans Machina Studio, étape 5 : **« Générer l'application »** crée le dossier de l'app (écriture directe avec Chrome ou Edge, sinon un zip). Ou, sur votre Mac, double-cliquez sur **« Nouvelle app.command »** : il copie l'app modèle dans `applications/<nom-de-l-app>/`, y met votre `config.json` (le plus récent de Téléchargements) et ouvre Xcode. Ensuite ▶ pour la lancer, et *Product > Archive* pour créer le `.ipa`. Détails : `app-ios/LISEZMOI.md`.
