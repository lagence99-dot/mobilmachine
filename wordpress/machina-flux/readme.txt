=== Machina Flux ===
Contributors: machina
Tags: json, rest api, mobile app, feed, rss
Requires at least: 6.0
Requires PHP: 7.4
Stable tag: 0.2.1
License: GPLv2 or later
License URI: https://www.gnu.org/licenses/gpl-2.0.html

Liste tous les flux JSON et RSS du site par catégorie et fournit un flux JSON prêt pour les applications mobiles Machina.

== Description ==

Machina Flux ajoute un menu « Machina » dans l'administration. Il affiche, onglet par onglet, tous les flux disponibles :

* Catégories (avec sous-catégories)
* Types de contenu (articles, pages, types personnalisés publics)
* Étiquettes
* Diagnostic : HTTPS, permaliens, accès public à l'API, extensions de sécurité qui pourraient bloquer le flux

Chaque ligne propose trois adresses à copier en un clic : le flux Machina (JSON simplifié pour l'app), l'API REST native de WordPress et le flux RSS.

Adresses publiques ajoutées :

* `/wp-json/machina/v1/flux` : catalogue de tous les flux du site
* `/wp-json/machina/v1/youtube?chaine=@nom` : vidéos d’une chaîne ou playlist YouTube, au même format que les articles
* `/wp-json/machina/v1/contenu?url=…` : un seul article ou une page, au même format
* `/wp-json/machina/v1/articles` : articles en JSON simplifié (titre, extrait, contenu, date, image en plusieurs tailles, auteur, catégories, champs ACF)

Paramètres : `categorie`, `etiquette`, `type`, `recherche`, `par_page`, `page`, `contenu`.

Seuls les contenus publiés et sans mot de passe sont exposés. Les réponses sont mises en cache 10 minutes et renouvelées dès qu'un contenu change.

Filtre pour les développeurs : `machina_flux_article` permet de modifier les données d'un article dans le flux.

== Installation ==

1. Dans WordPress : Extensions > Ajouter > Téléverser une extension, choisissez `machina-flux.zip`.
2. Activez l'extension.
3. Ouvrez le menu « Machina » et copiez l'adresse du flux voulu.

== Frequently Asked Questions ==

= Le flux affiche une erreur 401 ou 403 =

Une extension de sécurité ou le pare-feu de l'hébergeur bloque l'API REST pour les visiteurs. Autorisez au moins `/wp-json/machina/v1/`. L'onglet Diagnostic signale les extensions connues pour cela.

= Faut-il ACF ? =

Non. Si Advanced Custom Fields est actif, les champs personnalisés sont ajoutés automatiquement.

== Changelog ==

= 0.2.1 =
* Nouveau : /wp-json/machina/v1/contenu?url=… renvoie un seul article ou une seule page (écran Présentation).
* Le catalogue donne une image par catégorie (accueil en mosaïque) et est mis en cache.

= 0.2.0 =
* Nouveau : flux YouTube (chaîne ou playlist) via /wp-json/machina/v1/youtube, et onglet YouTube dans le menu Machina.

= 0.1.4 =
* Ajoute la première vidéo de l’article (champ « video ») pour le flux vertical plein écran.

= 0.1.3 =
* Ajoute la légende de l’image à la une (crédit photo) dans le flux.

= 0.1.2 =
* Le flux peut être lu depuis n’importe quel site ou fichier local (en-têtes CORS), même derrière un cache.

= 0.1.1 =
* Compatible PHP 7.4 et plus, WordPress 6.0 et plus.

= 0.1.0 =
* Première version : page des flux par catégorie, type de contenu et étiquette, diagnostic, routes /flux et /articles.
