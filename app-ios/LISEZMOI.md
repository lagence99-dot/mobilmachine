# App modèle Machina pour iPhone

Le projet Xcode de l'app. Elle lit `Machina/config.json`, le fichier exporté par Machina Studio, et devient votre app : nom, style Magazine, onglets, Actualités, Flux vertical, YouTube, pages WordPress, carte, contact…

- Langage : Swift et SwiftUI, sans aucune dépendance externe.
- iOS 17 minimum, compilé avec Xcode 26 (SDK iOS 26, Liquid Glass automatique).
- iPhone et iPad.

## 1. Récupérer le projet sur votre Mac

Décompressez `mobilmachine.zip` et placez le dossier `mobilmachine` dans **Documents**.

Ou, dans l'app **Terminal** :

```bash
cd ~/Documents && git clone https://github.com/lagence99-dot/mobilmachine.git
```

## 2. Créer une app à partir de votre configuration

Ce dossier `app-ios` est **l'app modèle** : on n'y touche pas, c'est la base. Chaque app que vous créez en est une copie complète, rangée dans `mobilmachine/applications/` :

```
mobilmachine/
├── Nouvelle app.command          ← double-cliquez ici
├── app-ios/                      ← l'app modèle (la base)
└── applications/
    ├── secrets-de-maquillage/    ← une app = un dossier
    │   ├── Machina.xcodeproj     ← s'ouvre dans Xcode
    │   └── Machina/config.json   ← sa configuration
    └── balades-moto/
```

**Le plus simple : depuis Machina Studio.** À l'étape 5, cliquez sur **« Générer l'application »**.
- Avec **Chrome ou Edge**, et `MachinaStudio.html` ouvert sur votre Mac : la première fois, le Studio vous demande de choisir le dossier `Documents/mobilmachine`. Il écrit ensuite l'app directement dans `applications/<nom-de-votre-app>`. Ouvrez ce dossier et double-cliquez sur `Machina.xcodeproj`.
- Avec **Safari** (ou la page en ligne) : le Studio télécharge `<nom-de-votre-app>.zip`, que Safari décompresse tout seul. Déplacez le dossier obtenu dans `mobilmachine/applications`, puis double-cliquez sur `Machina.xcodeproj`.

**Autre méthode, avec le fichier à double-cliquer :**

1. Dans Machina Studio, étape 5 : **Télécharger config.json**. Le fichier arrive dans Téléchargements.
2. Dans le Finder, ouvrez `mobilmachine` et **double-cliquez sur « Nouvelle app.command »**. Il prend le `config.json` le plus récent de Téléchargements, crée le dossier `applications/<nom-de-votre-app>`, y copie toute l'app modèle, met votre configuration au bon endroit, puis **ouvre l'app dans Xcode**.
3. Si vous refaites la même app (même nom) plus tard, son dossier est **mis à jour** : nouvelle configuration et code à jour, en gardant vos réglages Xcode (Team, signature) et votre icône.

**La toute première fois**, le Mac peut bloquer le fichier téléchargé (« Apple n'a pas pu vérifier… »). Faites un clic droit sur « Nouvelle app.command », choisissez **Ouvrir**, puis confirmez avec **Ouvrir**. Ou bien, une fois pour toutes, dans le Terminal :

```bash
xattr -dr com.apple.quarantine ~/Documents/mobilmachine
```

Depuis le Terminal, la même chose : `./outils/nouvelle-app.sh` (ou `./outils/nouvelle-app.sh chemin/vers/config.json`).

## 3. Lancer l'app

1. Dans le Xcode ouvert par l'étape 2, choisissez en haut un **simulateur**, par exemple « iPhone 17 », puis cliquez sur **▶**.
2. Sur **votre iPhone**, gratuitement :
   1. Branchez l'iPhone au Mac.
   2. Dans Xcode, ouvrez la cible **Machina > Signing & Capabilities** et choisissez votre **Team** (votre identifiant Apple ; ajoutez-le via *Xcode > Réglages > Comptes* si besoin).
   3. Si Xcode signale que l'identifiant est déjà pris, changez **Bundle Identifier**, par exemple `fr.votrenom.machina`.
   4. Sur l'iPhone, activez *Réglages > Confidentialité et sécurité > Mode développeur*, puis redémarrez-le.
   5. Choisissez votre iPhone en haut de Xcode, puis cliquez sur **▶**. Au premier lancement, l'iPhone demande d'autoriser le développeur dans *Réglages > Général > VPN et gestion de l'appareil*.

   Avec un identifiant Apple gratuit, l'app reste installée 7 jours. Il suffit de relancer ▶ ensuite.

## 4. Créer le fichier .ipa

Il faut le compte **Apple Developer** (99 $/an).

1. En haut de Xcode, choisissez la destination **Any iOS Device (arm64)**.
2. Menu **Product > Archive**.
3. Dans la fenêtre Organizer : **Distribute App**, puis l'une de ces options :
   - **TestFlight & App Store** : pour faire tester l'app par invitation, puis la publier ;
   - **Release Testing** : produit un `.ipa` à installer avec Apple Configurator 2 sur des iPhone enregistrés.

## Changer l'icône

Dans le dossier de **votre** app (`applications/<nom>/`), remplacez les trois images de `Machina/Assets.xcassets/AppIcon.appiconset/` (1024 × 1024 px) : version normale, sombre et teintée.

## Si la compilation échoue

Ce code a été écrit sans Mac : sa syntaxe a été vérifiée, mais il n'a pas encore été compilé. Si Xcode affiche des erreurs (pastilles rouges), faites une capture de la liste d'erreurs (icône ⚠️ dans la colonne de gauche) et envoyez-la à Claude, qui corrigera.
