# App modèle Machina pour iPhone

Le projet Xcode de l'app. Elle lit `Machina/config.json`, le fichier exporté par Machina Studio, et devient votre app : nom, style Magazine, onglets, Actualités, Flux vertical, YouTube, pages WordPress, carte, contact…

- Langage : Swift et SwiftUI, sans aucune dépendance externe.
- iOS 17 minimum, compilé avec Xcode 26 (SDK iOS 26, Liquid Glass automatique).
- iPhone et iPad.

## 1. Récupérer le projet sur votre Mac

Dans l'app **Terminal** :

```bash
cd ~/Documents
git clone https://github.com/lagence99-dot/mobilmachine.git
```

Si le Mac demande d'installer les « outils de ligne de commande », acceptez. Sinon, sur github.com : bouton **Code > Download ZIP**, puis décompressez.

## 2. Mettre votre configuration

Votre `config.json` est dans Téléchargements :

```bash
cd ~/Documents/mobilmachine
./outils/preparer-app-ios.sh
```

Le script copie `~/Downloads/config.json` dans l'app, reprend le nom et l'identifiant de l'app, puis ouvre Xcode.

Sans le script : ouvrez `app-ios/Machina.xcodeproj`, puis glissez votre `config.json` sur le fichier `config.json` du dossier **Machina** dans Xcode, en choisissant **Remplacer**.

Le projet contient déjà une configuration de démonstration branchée sur secretsdemaquillage.fr.

## 3. Lancer l'app

1. En haut de Xcode, choisissez un **simulateur**, par exemple « iPhone 17 », puis cliquez sur **▶**.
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

Remplacez les trois images de `Machina/Assets.xcassets/AppIcon.appiconset/` (1024 × 1024 px) : version normale, sombre et teintée.

## Si la compilation échoue

Ce code a été écrit sans Mac : sa syntaxe a été vérifiée, mais il n'a pas encore été compilé. Si Xcode affiche des erreurs (pastilles rouges), faites une capture de la liste d'erreurs (icône ⚠️ dans la colonne de gauche) et envoyez-la à Claude, qui corrigera.
