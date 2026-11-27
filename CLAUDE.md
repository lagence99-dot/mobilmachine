# Mémoire du projet Machina

Ce fichier sert de mémoire au projet. Une nouvelle session de travail doit le lire en premier : il résume d'où vient le projet, ce qui a été décidé et pourquoi, et où l'on en est.

## Origine

- **LaMachina** (2013, éditeur « wcomweb ») est une application **macOS** en Objective-C (Xcode 4.6, Mac OS X 10.8, x86_64). Ce n'est pas l'app iPhone elle-même mais un **générateur d'apps iPhone et Android** : on y choisissait un type de menu, le nombre de vues et le contenu de chaque vue, puis l'outil écrivait des fichiers `.txt` / `.json` et des images dans `~/MobileMachina/<NomApp>/`.
- Les apps modèles iPhone et Android qui lisaient ces fichiers **ne sont pas disponibles** (seul le `.app` du générateur a été retrouvé). Il est archivé tel quel dans `archive/LaMachina-2013.zip`.
- Ce que l'analyse du binaire a permis de retrouver (noms de classes, de méthodes et de clés) :
  - **5 menus** : Tab Bar, Menu bouton (dashboard), Menu scroll, Menu « Facebook » (slide-out), Menu swipe Android.
  - **11 types de vues** : Présentation, Sous-menu, Diaporama, Diaporama News (flux WordPress/RSS), Map, List, Recherche / Recherche alpha, Event, Contact, PDF, Autour de moi, Web view.
  - Les clés de configuration de l'époque : `titreDeLaVue`, `couleurNavBar`, `couleurFond`, `imageFond`, `imageNavBar`, `imageBoutonRetour`, `wordpressUrl`, `fluxType`, `fluxSource`, `formatTemps`, `dureeAvantRechargementDesDonnees`, `nombreDArticleATelecharger`, `mail`, `tel`, `pdfName`, `mapFichierConfig`…

## Décision : reconstruire, pas décompiler

On ne retrouve pas un projet Xcode à partir d'un `.app`. On a donc **reconstruit le système** en version moderne :

1. **Machina Studio** (`studio/MachinaStudio.html`) : le nouveau configurateur, une page web autonome en un seul fichier. Il remplace LaMachina et produit un `config.json`.
2. **Machina Flux** (`wordpress/machina-flux/`) : une extension WordPress qui fournit le contenu en JSON pour l'app.
3. **L'app modèle iPhone** (`app-ios/`) : projet Xcode en Swift/SwiftUI qui lit `config.json`. Version d'essai **pas encore compilée** (voir plus bas). L'app Android reste à faire.

## Machina Studio (configurateur)

- Un fichier HTML, sans serveur ni installation. Publié aussi comme page privée sur claude.ai : https://claude.ai/artifact/3fQLJsAy8SfqUyg2Ea1xBz
- **À ouvrir en fichier local sur Mac** pour l'aperçu réel : la page claude.ai interdit les connexions vers d'autres sites (flux, pages web, YouTube ne s'y chargent pas ; un message l'explique).
- Les réglages sont gardés dans le navigateur (`localStorage`, clé `machina-studio-v3`). On les sauvegarde et les transfère avec « Copier le JSON » / « Importer un config.json ».
- **Design 2026** (demande du client, inspiré des générateurs d'apps du marché sans en copier l'identité) : fond dégradé chaud, grandes cartes arrondies, gros titres avec un mot en couleur (« Quelle app voulez-vous *créer* ? »), stepper illustré (icônes reliées par une ligne de progression), gros bouton « Suivant → » collé en bas, aperçu « en temps réel » à droite.
- **Parcours en 6 étapes** : 1. **Votre app** : nom, identifiant, galerie de **10 modèles** filtrables (Magazine, Créateur de contenu, Restaurant, Commerce local, Guide touristique, École, Association, Événements, Services et rendez-vous, Beauté et bien-être), chacun avec écrans, navigation et style ; appliquer un modèle se peut annuler · 2. **Style** : **6 styles prêts à l'emploi** (Épure, Élégance, Nuit, Nature, Pop, Océan) dessinés en mini-téléphones, puis « Affiner le style » (couleur, apparence, **police des titres** helvetica/system/serif/rounded, style des pages, icône) · 3. **Navigation** illustrée · 4. **Écrans** · 5. **Vérification** · 6. **Publication**. `STEPS`, `LAST` et `CHECK_STEP` dans le code ; les sections portent `data-step`.
- **Type d'écran « Carte du restaurant »** (`menu`) : saisie « ## Rubrique » puis « nom ; prix ; description ; image ; étiquettes » ; exporté en `{devise, sections:[{titre, plats:[{nom, prix, description, image, tags}]}]}`. Aperçu : rubriques en pastilles, plats avec photo et prix, fiche du plat. App iPhone : `Menu.swift` (`MenuView`, `DishRow`, `DishView`).
- Le `config.json` contient `design.police` ; l'app iPhone l'applique aux titres (`Theme.titleFont`).
- Étape 6 (Publication) en détail :
     - **Version HTML consultable** : un seul fichier `.html` qui contient l'app sans l'éditeur. Sur téléphone, l'app occupe tout l'écran ; sur ordinateur, elle s'affiche dans un cadre de téléphone. Les contenus se chargent en direct. Techniquement, c'est le Studio lui-même, avec la configuration intégrée dans `<script id="machina-embedded">`, qui passe en mode `app-mode`.
     - **Générer l'application** (bouton principal) : produit le dossier de l'app prêt pour Xcode, avec les mêmes règles que `nouvelle-app.sh` (nom de dossier sans accents, nom affiché et identifiant repris dans le `project.pbxproj` ; une app existante garde son `.xcodeproj` et son icône).
       - **Chrome / Edge** en fichier local : File System Access API (`showDirectoryPicker`). Le dossier `mobilmachine` est choisi une fois et mémorisé dans IndexedDB. L'app est écrite dans `applications/<nom>/` à partir du `app-ios` de ce dossier, ou à défaut de la copie intégrée.
       - **Safari / page claude.ai** : téléchargement de `<nom>.zip`, construit dans le navigateur (zip sans compression, écrit à la main) à partir de la **copie de l'app modèle intégrée au Studio** (`<script id="machina-modele">`).
       - **Règle :** après toute modification de `app-ios/`, lancer `python3 outils/integrer-modele.py` pour mettre à jour cette copie dans `studio/MachinaStudio.html`, puis republier l'artifact. L'export « HTML consultable » retire cette copie.
     - **App iPhone (.ipa) / Android (.apk)** : la procédure Xcode (test gratuit sur iPhone, puis Archive > Distribute App : TestFlight & App Store, ou Release Testing installé via Apple Configurator 2). L’app modèle iPhone existe (`app-ios`) ; Android reste à faire.
     - **Fichier de configuration** : copier, télécharger, importer `config.json`.
- Sur la page claude.ai, les téléchargements passent par la capacité d'artifact `downloads` ; en fichier local, par le téléchargement classique du navigateur.
- **Navigation** (règles 2026) : barre d'onglets (recommandée, 3 à 5 onglets, onglet « Plus » au-delà) ; accueil en tuiles ; menu latéral (déconseillé). Sur grand écran / pliable : barre latérale iOS, rail Android.
- **Types d'écrans** : Présentation (saisie manuelle **ou** article/page WordPress), Sous-menu, Galerie, **Actualités**, **Flux vertical**, Carte, Liste, Recherche, Événements, Contact, Documents PDF, Autour de moi, Page web. Chaque écran peut être « Sans icône ».
- **Style « Magazine »** (choix par défaut, voulu par le client) : Helvetica Neue **Light** (Roboto Light sur Android, Arial en repli), noir et blanc, images **pleine largeur**, coins carrés, rubriques horizontales en haut. Inspiré des apps de presse magazine sans en reprendre l'identité.
- **Actualités** : rubriques tirées des catégories ; **chaque jour commence par une grande image** pleine largeur avec un encart (« AUJOURD'HUI », « HIER », « 24 NOVEMBRE ») ; liste avec vignette, catégorie, heure ; article complet (chapô, auteur, « À lire également ») ; **visionneuse plein écran** des images (fond flouté, crédit photo, plein écran si l'image fait au moins 1 080 px de large).
- **Flux vertical** (format réseaux sociaux) : un contenu par écran, image ou vidéo **en plein écran, agrandie depuis le centre** (jamais de bandes floutées) ; glisser vers le haut / le bas ; titre, texte et « Lire la suite » en bas ; favori, enregistrer, partager sur le côté. Option **accueil en mosaïque** (6, 8, 9 ou 10 vignettes de catégories) avec bouton retour.
- **Sources de flux** : WordPress (Machina Flux, sinon API REST standard `wp/v2`), RSS, **YouTube** (via le relais de Machina Flux). Secours : « Coller le JSON du flux ».
- Normes intégrées : iOS 26 Liquid Glass (barre d'onglets flottante en verre), Android 16 / Material 3 Expressive (bord à bord, retour prédictif, rail sur grand écran), icônes iOS en couches (par défaut, sombre, transparente, teintée) et Android adaptative avec couche monochrome, SDK iOS 26 obligatoire depuis avril 2026. Les règles 2027 (iOS 27, Android 17, iPhone pliable) restent **à vérifier** : elles n'étaient pas connues au moment de l'écriture.

## Machina Flux (extension WordPress), version 0.2.1

- Compatible **PHP 7.4+** et WordPress 6.0+. Le site du client tourne en PHP 8.0.30, ce qui a imposé de baisser l'exigence initiale (8.1).
- Menu admin « Machina » avec les onglets Catégories, Types de contenu, Étiquettes, **YouTube**, Diagnostic. Chaque ligne propose de copier le flux Machina, l'API WordPress ou le RSS.
- Routes publiques (`/wp-json/machina/v1/…`) :
  - `flux` : catalogue des flux, avec une image par catégorie ; mis en cache.
  - `articles` : paramètres `categorie`, `etiquette`, `type`, `recherche`, `par_page`, `page`, `contenu`. Renvoie titre, extrait, contenu, date, lien, auteur, image (url, grande, vignette, alt, légende), catégories, première vidéo, champs ACF. Mis en cache 10 minutes.
  - `contenu?url=…` : un seul article ou une seule page (écran Présentation).
  - `youtube?chaine=@nom|UC…|PL…` : les 15 dernières vidéos d'une chaîne ou d'une playlist, lues depuis le flux public de YouTube sans clé ; Shorts reconnus ; mis en cache 30 minutes.
- En-têtes CORS `Access-Control-Allow-Origin: *` sur ces routes, pour que l'aperçu en fichier local puisse lire le flux même derrière WP Super Cache.
- Filtre pour les développeurs : `machina_flux_article`.
- Pour créer le zip à téléverser dans WordPress : `./outils/zip-extension.sh`.

## Site du client

- https://secretsdemaquillage.fr : WordPress en HTTPS, PHP 8.0.30, WP Super Cache, Site Kit by Google. L'extension Machina Flux y est installée et son flux fonctionne, par exemple `https://secretsdemaquillage.fr/wp-json/machina/v1/articles?categorie=beaute`.

## Préférences du client

- Échanges **en français**, explications simples (pas de jargon non expliqué).
- Design : épuré, luxe, typographie fine (Helvetica Light), images pleine largeur, beaucoup de blanc.
- Livrer des fichiers prêts à l'emploi : le `MachinaStudio.html` local et le zip de l'extension.

## App modèle iPhone (`app-ios/`), version d'essai

- Projet `app-ios/Machina.xcodeproj` (format Xcode 16+, objectVersion 77, dossier `Machina/` synchronisé : tout fichier ajouté dans ce dossier entre automatiquement dans l'app). Swift 5, SwiftUI, iOS 17 minimum, iPhone et iPad, **aucune dépendance**.
- `Machina/config.json` : la configuration embarquée. Par défaut, une démo branchée sur secretsdemaquillage.fr (À la une, Beauté, Stories avec mosaïque de 6, Le site).
- Fichiers : `MachinaApp.swift` (chargement de config.json), `Config.swift` (modèle du JSON), `Theme.swift` (style Magazine en Helvetica Neue Light), `Feed.swift` (flux Machina Flux, `wp/v2`, RSS, YouTube via le relais ; mêmes règles d'adresses que le Studio), `RootView.swift` (onglets, tuiles, menu latéral ; `ScreenView` aiguille par type), `ActusView.swift`, `ArticleView.swift`, `StoryView.swift` (mosaïque et flux vertical paginé, `.scrollTargetBehavior(.paging)`), `Screens.swift` (autres écrans, MapKit), `Components.swift` (WKWebView pour le HTML des articles et pour YouTube, AVPlayer en boucle, visionneuse d'images), `Format.swift` (dates en français).
- **Une app = un dossier** (demande du client) : `app-ios/` est la base, jamais modifiée. **« Nouvelle app.command »** (double-clic dans le Finder), qui lance `outils/nouvelle-app.sh`, prend le `config*.json` le plus récent de `~/Downloads` (ou un chemin donné), copie toute l'app modèle dans `applications/<nom-de-l-app>/` (nom en minuscules sans accents), y met `Machina/config.json`, reprend le nom affiché et l'identifiant dans le `project.pbxproj`, puis ouvre Xcode. Si le dossier existe déjà, il met à jour le code et la configuration en gardant le `.xcodeproj` (Team, signature) et l'icône (`Assets.xcassets`). N'utilise que `cp`, `find`, `perl`, `plutil` et `open` (outils présents sur tout Mac). `applications/` est exclu de git.
- Le client a placé le projet dans `~/Documents/mobilmachine` sur son Mac.
- **Compile et tourne** dans le simulateur chez le client (27 novembre 2026), avec une config en menu latéral (écrans « Actualités » et « MODE »).
- Corrigé après ce premier essai : le menu latéral était une feuille qui montait du bas. C'est maintenant un panneau qui **glisse depuis la gauche** (`DrawerNavigator` + `DrawerPanel`), avec ombre, glisser pour ouvrir et fermer. Changer d'écran affichait toujours le premier flux : SwiftUI réutilisait la vue et son `@State`. **Règle : quand une même place affiche des écrans différents, mettre `.id(...)` sur `ScreenView`** pour que chaque écran recharge son flux.
- Historique : écrit depuis un environnement Linux sans Swift. Seule la syntaxe a été vérifiée (tree-sitter) ; le fichier projet a été relu par un analyseur. La première compilation se fait sur le Mac du client : corriger les erreurs qu'il remonte (captures de la liste d'erreurs de Xcode).
- Mode d'emploi pour le client : `app-ios/LISEZMOI.md` (clone, script, simulateur, iPhone avec un identifiant Apple gratuit, Archive vers `.ipa`).

## Prochaine étape

1. **Première compilation de l'app iPhone** sur le Mac du client, puis correction des erreurs éventuelles.
2. **App modèle Android** (Kotlin et Jetpack Compose, même `config.json`), pour produire un `.apk`.
3. Icône générée depuis le Studio (aujourd'hui, une icône « M » provisoire).

**Le client veut pouvoir générer un `.ipa`** pour installer l'app sur un iPhone sans passer par l'App Store. Il faut le prévoir dans l'app modèle :
- `config.json` est le seul fichier à remplacer.
- Test gratuit via Xcode, avec un identifiant Apple et le mode développeur activé sur l'iPhone ; l'app reste installée 7 jours.
- `.ipa` via Archive > Distribute App, ce qui exige le compte Apple Developer (99 $/an).
- `.apk` installable directement pour Android.

Un `.ipa` ne peut pas être produit depuis l'environnement Linux de Claude : il faut un Mac avec Xcode (ou un service de build macOS dans le cloud, par exemple Codemagic ou GitHub Actions avec un runner macOS, en option à étudier).

## Points de vigilance

- Le site claude.ai bloque les connexions externes : pour tester les flux, toujours utiliser le fichier local.
- YouTube : lecteur officiel obligatoire (youtube-nocookie) ; l'adresse en `@nom` peut échouer depuis un serveur, il faut alors l'identifiant `UC…`.
- Les textes enregistrés par d'anciennes versions locales pouvaient avoir des accents abîmés (« Ã© ») : une réparation automatique est faite au chargement.
