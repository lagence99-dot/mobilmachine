# Machina

La nouvelle version de **LaMachina**, un générateur d'applications iPhone et Android créé en 2013 et reconstruit en 2026 selon les règles actuelles d'Apple et de Google.

| Dossier | Contenu |
|---|---|
| `studio/MachinaStudio.html` | **Machina Studio**, le configurateur : identité, navigation, écrans, style Magazine, aperçu iPhone/Android interactif, export de `config.json`. |
| `wordpress/machina-flux/` | **Machina Flux**, l'extension WordPress qui fournit articles, pages, catégories et vidéos YouTube en JSON pour l'app. |
| `docs/config-exemple.json` | Un exemple de fichier de configuration produit par le Studio. |
| `archive/LaMachina-2013.zip` | Le générateur macOS d'origine (2013), conservé pour référence. |
| `CLAUDE.md` | La mémoire du projet : historique, décisions, état d'avancement, prochaine étape. |

## Utiliser Machina Studio

1. Téléchargez `studio/MachinaStudio.html` et ouvrez-le en double-cliquant, dans Safari ou Chrome sur Mac.
2. Configurez l'app, étape par étape. L'aperçu à droite charge vos vrais contenus.
3. En bas, **Copier le JSON** donne le `config.json` de l'app.

Le fichier doit être ouvert **depuis l'ordinateur** pour que l'aperçu charge les flux, les pages web et les vidéos.

## Installer Machina Flux sur WordPress

1. Créez le zip : `./outils/zip-extension.sh` (il est écrit dans `dist/machina-flux.zip`).
2. Dans WordPress : **Extensions > Ajouter > Téléverser une extension**, puis activez-la.
3. Le menu **Machina** liste les adresses de flux à copier dans le Studio.

Prérequis : PHP 7.4 ou plus, WordPress 6.0 ou plus, site en HTTPS.

## Prochaine étape

L'app modèle iPhone et Android qui lit `config.json` (voir `CLAUDE.md`).
