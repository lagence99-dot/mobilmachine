<?php
/**
 * Page d'administration « Machina » : liste des flux par onglet et diagnostic.
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

class Machina_Flux_Admin {

	const SLUG = 'machina-flux';

	private static $instance = null;

	public static function instance() {
		if ( null === self::$instance ) {
			self::$instance = new self();
		}
		return self::$instance;
	}

	private function __construct() {
		add_action( 'admin_menu', array( $this, 'menu' ) );
		add_action( 'admin_enqueue_scripts', array( $this, 'assets' ) );
		add_filter( 'plugin_action_links_' . plugin_basename( MACHINA_FLUX_PATH . 'machina-flux.php' ), array( $this, 'action_link' ) );
	}

	public function menu() {
		add_menu_page(
			'Machina · Flux de l’app',
			'Machina',
			'edit_posts',
			self::SLUG,
			array( $this, 'render' ),
			'dashicons-smartphone',
			58
		);
	}

	public function action_link( $links ) {
		$url = admin_url( 'admin.php?page=' . self::SLUG );
		array_unshift( $links, '<a href="' . esc_url( $url ) . '">Voir les flux</a>' );
		return $links;
	}

	public function assets( $hook ) {
		if ( 'toplevel_page_' . self::SLUG !== $hook ) {
			return;
		}
		wp_enqueue_style( 'machina-flux-admin', MACHINA_FLUX_URL . 'assets/admin.css', array(), MACHINA_FLUX_VERSION );
		wp_enqueue_script( 'machina-flux-admin', MACHINA_FLUX_URL . 'assets/admin.js', array(), MACHINA_FLUX_VERSION, true );
	}

	private function tabs() {
		return array(
			'categories' => 'Catégories',
			'types'      => 'Types de contenu',
			'etiquettes' => 'Étiquettes',
			'youtube'    => 'YouTube',
			'diagnostic' => 'Diagnostic',
		);
	}

	public function render() {
		if ( ! current_user_can( 'edit_posts' ) ) {
			wp_die( esc_html__( 'Accès refusé.', 'machina-flux' ) );
		}

		$tabs    = $this->tabs();
		// Lecture seule d'un onglet : aucune action n'est déclenchée, pas de nonce nécessaire.
		$current = isset( $_GET['tab'] ) ? sanitize_key( wp_unslash( $_GET['tab'] ) ) : 'categories'; // phpcs:ignore WordPress.Security.NonceVerification.Recommended
		if ( ! isset( $tabs[ $current ] ) ) {
			$current = 'categories';
		}
		$cat = Machina_Flux::catalogue();
		?>
		<div class="wrap machina-flux">
			<h1>Machina · Flux de l’app</h1>
			<p class="machina-intro">
				Copiez l’adresse d’un flux et collez-la dans Machina Studio, champ <strong>« Adresse du site ou du flux »</strong> d’un écran Actualités.
				Le <strong>flux Machina</strong> est déjà mis en forme pour l’app (titre, extrait, image, date, catégories, champs ACF).
			</p>

			<div class="machina-catalogue">
				<span>Catalogue complet du site</span>
				<code><?php echo esc_html( $cat['catalogue'] ); ?></code>
				<button type="button" class="button machina-copy" data-copy="<?php echo esc_attr( $cat['catalogue'] ); ?>">Copier</button>
				<a class="button" href="<?php echo esc_url( $cat['catalogue'] ); ?>" target="_blank" rel="noopener">Ouvrir</a>
			</div>

			<nav class="nav-tab-wrapper">
				<?php foreach ( $tabs as $key => $label ) : ?>
					<a href="<?php echo esc_url( add_query_arg( array( 'page' => self::SLUG, 'tab' => $key ), admin_url( 'admin.php' ) ) ); ?>"
						class="nav-tab <?php echo $key === $current ? 'nav-tab-active' : ''; ?>">
						<?php echo esc_html( $label ); ?>
						<?php if ( 'categories' === $key ) : ?><span class="count">(<?php echo (int) count( $cat['categories'] ); ?>)</span><?php endif; ?>
						<?php if ( 'types' === $key ) : ?><span class="count">(<?php echo (int) count( $cat['typesContenu'] ); ?>)</span><?php endif; ?>
						<?php if ( 'etiquettes' === $key ) : ?><span class="count">(<?php echo (int) count( $cat['etiquettes'] ); ?>)</span><?php endif; ?>
					</a>
				<?php endforeach; ?>
			</nav>

			<div class="machina-panel">
				<?php
				switch ( $current ) {
					case 'types':
						$this->table( $cat['typesContenu'], 'type de contenu' );
						break;
					case 'etiquettes':
						$this->table( $cat['etiquettes'], 'étiquette' );
						break;
					case 'youtube':
						$this->youtube();
						break;
					case 'diagnostic':
						$this->diagnostic();
						break;
					default:
						$this->table( $this->sort_tree( $cat['categories'] ), 'catégorie' );
				}
				?>
			</div>
		</div>
		<?php
	}

	/**
	 * Range les catégories en arborescence (parents puis enfants) et ajoute la profondeur.
	 */
	private function sort_tree( array $items, $parent = 0, $depth = 0 ) {
		$out = array();
		foreach ( $items as $item ) {
			if ( (int) $item['parent'] === (int) $parent ) {
				$item['profondeur'] = $depth;
				$out[]              = $item;
				$out                = array_merge( $out, $this->sort_tree( $items, $item['id'], $depth + 1 ) );
			}
		}
		return $out;
	}

	private function table( array $rows, $label ) {
		if ( ! $rows ) {
			echo '<p>Aucune ' . esc_html( $label ) . ' pour le moment.</p>';
			return;
		}
		?>
		<p class="machina-filter">
			<label for="machina-search" class="screen-reader-text">Filtrer</label>
			<input type="search" id="machina-search" placeholder="Filtrer par nom…" class="regular-text">
		</p>
		<table class="widefat striped machina-table">
			<thead>
				<tr>
					<th scope="col">Nom</th>
					<th scope="col" class="num">Contenus</th>
					<th scope="col">Flux Machina (JSON pour l’app)</th>
					<th scope="col">Autres formats</th>
				</tr>
			</thead>
			<tbody>
			<?php foreach ( $rows as $row ) : ?>
				<tr data-name="<?php echo esc_attr( strtolower( remove_accents( $row['nom'] ) ) ); ?>">
					<td class="name">
						<?php echo esc_html( str_repeat( '— ', isset( $row['profondeur'] ) ? (int) $row['profondeur'] : 0 ) ); ?>
						<strong><?php echo esc_html( $row['nom'] ); ?></strong>
						<span class="slug"><?php echo esc_html( $row['slug'] ); ?></span>
					</td>
					<td class="num"><?php echo (int) $row['nombre']; ?></td>
					<td class="url">
						<code><?php echo esc_html( $row['machina'] ); ?></code>
						<span class="actions">
							<button type="button" class="button button-primary machina-copy" data-copy="<?php echo esc_attr( $row['machina'] ); ?>">Copier</button>
							<a class="button" href="<?php echo esc_url( $row['machina'] ); ?>" target="_blank" rel="noopener">Tester</a>
						</span>
					</td>
					<td class="other">
						<button type="button" class="button-link machina-copy" data-copy="<?php echo esc_attr( $row['wpRest'] ); ?>">Copier l’API WordPress</button>
						<?php if ( ! empty( $row['rss'] ) ) : ?>
							<button type="button" class="button-link machina-copy" data-copy="<?php echo esc_attr( $row['rss'] ); ?>">Copier le RSS</button>
						<?php endif; ?>
					</td>
				</tr>
			<?php endforeach; ?>
			</tbody>
		</table>
		<p class="machina-empty" hidden>Aucun résultat pour ce filtre.</p>
		<?php
	}

	private function youtube() {
		$base = rest_url( MACHINA_FLUX_NS . '/youtube' );
		?>
		<p class="machina-intro">
			Affichez les vidéos d’une chaîne ou d’une playlist YouTube dans l’app, en liste ou en flux vertical plein écran.
			Votre site lit le flux public de YouTube (aucune clé ni compte nécessaire), le met en cache 30 minutes et le transmet à l’app au même format que vos articles.
		</p>
		<p>
			<label for="machina-yt"><strong>Chaîne ou playlist YouTube</strong></label><br>
			<input type="text" id="machina-yt" class="regular-text" placeholder="https://www.youtube.com/@nomdelachaine" data-base="<?php echo esc_attr( $base ); ?>">
			<button type="button" class="button button-primary" id="machina-yt-go">Créer l’adresse du flux</button>
		</p>
		<p class="description">Acceptés : adresse de la chaîne (youtube.com/@nom), identifiant de chaîne (UC…), adresse d’une playlist (…list=PL…).</p>
		<div class="machina-catalogue" id="machina-yt-out" hidden>
			<span>Flux YouTube</span>
			<code></code>
			<button type="button" class="button machina-copy" data-copy="">Copier</button>
			<a class="button" href="#" target="_blank" rel="noopener">Tester</a>
		</div>
		<h2>Bon à savoir</h2>
		<ul class="ul-disc">
			<li>YouTube fournit les <strong>15 dernières vidéos</strong> de la chaîne, Shorts compris. Les Shorts sont repérés et affichés en vertical.</li>
			<li>Dans l’app, les vidéos sont lues avec le <strong>lecteur officiel YouTube</strong>, comme l’exigent ses conditions d’utilisation.</li>
			<li>Si l’adresse en @nom n’est pas reconnue, utilisez l’identifiant de la chaîne : sur YouTube, chaîne &gt; À propos &gt; Partager la chaîne &gt; Copier l’ID de la chaîne.</li>
		</ul>
		<?php
	}

	private function diagnostic() {
		$checks = array();

		// 1. Permaliens.
		$plain    = '' === (string) get_option( 'permalink_structure' );
		$checks[] = array(
			$plain ? 'warn' : 'ok',
			$plain
				? 'Les permaliens sont en « Simple » : les adresses utilisent ?rest_route=… Elles fonctionnent, mais un réglage « Titre de la publication » (Réglages > Permaliens) donne des adresses plus propres.'
				: 'Permaliens personnalisés : les adresses /wp-json/ sont disponibles.',
		);

		// 2. HTTPS.
		$https    = 0 === strpos( home_url(), 'https://' );
		$checks[] = array(
			$https ? 'ok' : 'err',
			$https
				? 'Le site est en HTTPS, comme l’exigent iOS et Android.'
				: 'Le site n’est pas en HTTPS : iOS et Android bloqueront le flux. Activez un certificat SSL chez votre hébergeur.',
		);

		// 3. Appel réel du catalogue depuis le serveur.
		$res = wp_remote_get(
			rest_url( MACHINA_FLUX_NS . '/flux' ),
			array(
				'timeout'   => 8,
				'sslverify' => apply_filters( 'https_local_ssl_verify', false ), // phpcs:ignore WordPress.NamingConventions.PrefixAllGlobals.NonPrefixedHooknameFound
			)
		);
		if ( is_wp_error( $res ) ) {
			$checks[] = array( 'warn', 'Le serveur n’a pas pu s’appeler lui-même (' . $res->get_error_message() . '). C’est fréquent chez certains hébergeurs : testez le bouton « Ouvrir » du catalogue dans votre navigateur.' );
		} else {
			$code     = (int) wp_remote_retrieve_response_code( $res );
			$checks[] = 200 === $code
				? array( 'ok', 'L’API répond (code 200). Le flux est accessible au public.' )
				: array( 'err', 'L’API répond avec le code ' . $code . '. Une extension de sécurité ou le pare-feu de l’hébergeur bloque probablement /wp-json/.' );
		}

		// 4. Extensions connues pour bloquer l'API REST.
		if ( ! function_exists( 'is_plugin_active' ) ) {
			require_once ABSPATH . 'wp-admin/includes/plugin.php';
		}
		$known = array(
			'disable-json-api/disable-json-api.php'           => 'Disable REST API',
			'disable-wp-rest-api/disable-wp-rest-api.php'     => 'Disable WP REST API',
			'wordfence/wordfence.php'                         => 'Wordfence',
			'better-wp-security/better-wp-security.php'       => 'Solid Security (iThemes)',
			'all-in-one-wp-security-and-firewall/wp-security.php' => 'All In One WP Security',
		);
		foreach ( $known as $file => $name ) {
			if ( is_plugin_active( $file ) ) {
				$checks[] = array( 'warn', $name . ' est actif : vérifiez qu’il n’interdit pas l’API REST aux visiteurs non connectés (au minimum pour /wp-json/machina/v1/).' );
			}
		}

		// 5. ACF.
		$checks[] = function_exists( 'get_fields' )
			? array( 'ok', 'Advanced Custom Fields est actif : les champs personnalisés sont ajoutés aux articles, dans « champs ».' )
			: array( 'info', 'Advanced Custom Fields n’est pas installé. Inutile sauf si vous voulez des champs en plus (prix, date d’événement, coordonnées GPS…).' );

		$labels = array(
			'ok'   => 'OK',
			'warn' => 'À vérifier',
			'err'  => 'Bloquant',
			'info' => 'Info',
		);
		?>
		<ul class="machina-checks">
			<?php foreach ( $checks as $c ) : ?>
				<li class="is-<?php echo esc_attr( $c[0] ); ?>"><span class="tag"><?php echo esc_html( $labels[ $c[0] ] ); ?></span><?php echo esc_html( $c[1] ); ?></li>
			<?php endforeach; ?>
		</ul>

		<h2>Paramètres du flux Machina</h2>
		<table class="widefat striped machina-params">
			<tbody>
				<tr><td><code>categorie</code></td><td>Slug ou numéro de catégorie</td><td><code>?categorie=actualites</code></td></tr>
				<tr><td><code>etiquette</code></td><td>Slug ou numéro d’étiquette</td><td><code>?etiquette=salon</code></td></tr>
				<tr><td><code>type</code></td><td>Type de contenu (post par défaut)</td><td><code>?type=page</code></td></tr>
				<tr><td><code>recherche</code></td><td>Texte recherché</td><td><code>?recherche=casque</code></td></tr>
				<tr><td><code>par_page</code> / <code>page</code></td><td>Nombre d’articles (1 à 50) et pagination</td><td><code>?par_page=10&amp;page=2</code></td></tr>
				<tr><td><code>contenu</code></td><td>0 pour un flux léger sans le texte complet</td><td><code>?contenu=0</code></td></tr>
			</tbody>
		</table>
		<p class="description">Les réponses sont mises en cache 10 minutes et renouvelées automatiquement dès qu’un article est publié ou modifié.</p>
		<?php
	}
}
