<?php
/**
 * Routes REST publiques :
 *   GET /wp-json/machina/v1/flux      Catalogue de tous les flux du site.
 *   GET /wp-json/machina/v1/articles  Articles en JSON simplifié pour l'app mobile.
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

class Machina_Flux_Rest {

	const CACHE_PREFIX = 'machina_flux_';
	const CACHE_TTL    = 10 * MINUTE_IN_SECONDS;

	private static $instance = null;

	public static function instance() {
		if ( null === self::$instance ) {
			self::$instance = new self();
		}
		return self::$instance;
	}

	private function __construct() {
		add_action( 'rest_api_init', array( $this, 'register_routes' ) );
		add_filter( 'rest_pre_serve_request', array( $this, 'cors_headers' ), 20, 3 );
	}

	/**
	 * Données publiques : autorise leur lecture depuis n'importe quelle origine
	 * (aperçu de Machina Studio, fichier local, autre domaine), même quand un cache
	 * de page ou un CDN a mémorisé la réponse pour une autre origine.
	 */
	public function cors_headers( $served, $result, $request ) {
		if ( $request instanceof WP_REST_Request && 0 === strpos( $request->get_route(), '/' . MACHINA_FLUX_NS ) && ! headers_sent() ) {
			header( 'Access-Control-Allow-Origin: *' );
			header( 'Access-Control-Allow-Methods: GET, OPTIONS' );
			header_remove( 'Access-Control-Allow-Credentials' );
		}
		return $served;
	}

	public function register_routes() {
		register_rest_route(
			MACHINA_FLUX_NS,
			'/youtube',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( $this, 'get_youtube' ),
				'permission_callback' => '__return_true',
				'args'                => array(
					'chaine'   => array(
						'description'       => 'Chaîne ou playlist YouTube : adresse, @nom, identifiant UC… ou PL…',
						'type'              => 'string',
						'required'          => true,
						'sanitize_callback' => 'sanitize_text_field',
					),
					'par_page' => array(
						'type'    => 'integer',
						'default' => 15,
						'minimum' => 1,
						'maximum' => 15,
					),
				),
			)
		);

		register_rest_route(
			MACHINA_FLUX_NS,
			'/contenu',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( $this, 'get_contenu' ),
				'permission_callback' => '__return_true',
				'args'                => array(
					'url' => array(
						'description'       => 'Adresse publique de l’article ou de la page.',
						'type'              => 'string',
						'sanitize_callback' => 'esc_url_raw',
					),
					'id'  => array(
						'type'    => 'integer',
						'minimum' => 1,
					),
				),
			)
		);

		register_rest_route(
			MACHINA_FLUX_NS,
			'/flux',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( $this, 'get_flux' ),
				'permission_callback' => '__return_true',
			)
		);

		register_rest_route(
			MACHINA_FLUX_NS,
			'/articles',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( $this, 'get_articles' ),
				'permission_callback' => '__return_true',
				'args'                => array(
					'categorie' => array(
						'description'       => 'Slug ou identifiant de catégorie.',
						'type'              => 'string',
						'sanitize_callback' => 'sanitize_text_field',
					),
					'etiquette' => array(
						'description'       => 'Slug ou identifiant d’étiquette.',
						'type'              => 'string',
						'sanitize_callback' => 'sanitize_text_field',
					),
					'type'      => array(
						'description'       => 'Type de contenu (post, page, ou type personnalisé public).',
						'type'              => 'string',
						'default'           => 'post',
						'sanitize_callback' => 'sanitize_key',
					),
					'recherche' => array(
						'description'       => 'Texte recherché.',
						'type'              => 'string',
						'sanitize_callback' => 'sanitize_text_field',
					),
					'par_page'  => array(
						'type'    => 'integer',
						'default' => 20,
						'minimum' => 1,
						'maximum' => 50,
					),
					'page'      => array(
						'type'    => 'integer',
						'default' => 1,
						'minimum' => 1,
					),
					'contenu'   => array(
						'description' => 'Inclure le contenu HTML complet (1) ou seulement l’extrait (0).',
						'type'        => 'boolean',
						'default'     => true,
					),
				),
			)
		);
	}

	public function get_flux() {
		$response = rest_ensure_response( Machina_Flux::catalogue() );
		$response->header( 'Cache-Control', 'public, max-age=300' );
		return $response;
	}

	public function get_articles( WP_REST_Request $request ) {
		$type  = $request['type'];
		$types = Machina_Flux::post_types();
		if ( ! isset( $types[ $type ] ) ) {
			return new WP_Error(
				'machina_type_inconnu',
				sprintf( 'Type de contenu inconnu ou non public : %s', $type ),
				array( 'status' => 400 )
			);
		}

		$query_args = array(
			'post_type'           => $type,
			'post_status'         => 'publish',
			'posts_per_page'      => (int) $request['par_page'],
			'paged'               => (int) $request['page'],
			'ignore_sticky_posts' => true,
			'has_password'        => false,
			'no_found_rows'       => false,
		);

		$tax_query = array();
		if ( ! empty( $request['categorie'] ) ) {
			$term = $this->find_term( $request['categorie'], 'category' );
			if ( ! $term ) {
				return new WP_Error( 'machina_categorie_inconnue', 'Catégorie introuvable.', array( 'status' => 404 ) );
			}
			$tax_query[] = array(
				'taxonomy' => 'category',
				'field'    => 'term_id',
				'terms'    => $term->term_id,
			);
		}
		if ( ! empty( $request['etiquette'] ) ) {
			$term = $this->find_term( $request['etiquette'], 'post_tag' );
			if ( ! $term ) {
				return new WP_Error( 'machina_etiquette_inconnue', 'Étiquette introuvable.', array( 'status' => 404 ) );
			}
			$tax_query[] = array(
				'taxonomy' => 'post_tag',
				'field'    => 'term_id',
				'terms'    => $term->term_id,
			);
		}
		if ( $tax_query ) {
			$query_args['tax_query'] = $tax_query; // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_tax_query
		}
		if ( ! empty( $request['recherche'] ) ) {
			$query_args['s'] = $request['recherche'];
		}

		$with_content = (bool) $request['contenu'];
		$cache_key    = self::CACHE_PREFIX . md5( wp_json_encode( array( $query_args, $with_content, wp_cache_get_last_changed( 'posts' ), wp_cache_get_last_changed( 'terms' ) ) ) );
		$data         = get_transient( $cache_key );

		if ( false === $data ) {
			$query    = new WP_Query( $query_args );
			$articles = array();
			foreach ( $query->posts as $post ) {
				$articles[] = $this->format_post( $post, $with_content );
			}
			$data = array(
				'total'    => (int) $query->found_posts,
				'pages'    => (int) $query->max_num_pages,
				'page'     => (int) $request['page'],
				'articles' => $articles,
			);
			set_transient( $cache_key, $data, self::CACHE_TTL );
		}

		$response = rest_ensure_response( $data );
		$response->header( 'X-WP-Total', (string) $data['total'] );
		$response->header( 'X-WP-TotalPages', (string) $data['pages'] );
		$response->header( 'Cache-Control', 'public, max-age=120' );
		return $response;
	}

	/**
	 * Un seul article ou une seule page (écran Présentation), au même format que /articles.
	 */
	public function get_contenu( WP_REST_Request $request ) {
		$id = (int) $request['id'];
		if ( ! $id && ! empty( $request['url'] ) ) {
			$url = $request['url'];
			$id  = url_to_postid( $url );
			if ( ! $id ) {
				// Dernier recours : le chemin de l'adresse comme chemin de page ou slug d'article.
				$path = trim( (string) wp_parse_url( $url, PHP_URL_PATH ), '/' );
				$page = $path ? get_page_by_path( $path, OBJECT, array_keys( Machina_Flux::post_types() ) ) : null;
				if ( ! $page && $path ) {
					$page = get_page_by_path( basename( $path ), OBJECT, array_keys( Machina_Flux::post_types() ) );
				}
				$id = $page ? (int) $page->ID : 0;
			}
		}

		$post  = $id ? get_post( $id ) : null;
		$types = Machina_Flux::post_types();
		if ( ! $post || 'publish' !== $post->post_status || ! empty( $post->post_password ) || ! isset( $types[ $post->post_type ] ) ) {
			return new WP_Error( 'machina_contenu_introuvable', 'Aucun article ni page publié à cette adresse.', array( 'status' => 404 ) );
		}

		$data     = array(
			'total'    => 1,
			'pages'    => 1,
			'page'     => 1,
			'articles' => array( $this->format_post( $post, true ) ),
		);
		$response = rest_ensure_response( $data );
		$response->header( 'Cache-Control', 'public, max-age=300' );
		return $response;
	}

	/**
	 * Vidéos d'une chaîne ou d'une playlist YouTube, au même format que /articles.
	 * Le site lit le flux public de YouTube (sans clé d'API) et le met en cache 30 minutes.
	 */
	public function get_youtube( WP_REST_Request $request ) {
		if ( ! function_exists( 'simplexml_load_string' ) ) {
			return new WP_Error( 'machina_youtube_xml', 'L’extension PHP SimpleXML est absente du serveur : demandez à votre hébergeur de l’activer.', array( 'status' => 500 ) );
		}

		$feed_url = $this->youtube_feed_url( $request['chaine'] );
		if ( is_wp_error( $feed_url ) ) {
			return $feed_url;
		}

		$limit     = (int) $request['par_page'];
		$cache_key = self::CACHE_PREFIX . 'yt_' . md5( $feed_url . '|' . $limit );
		$data      = get_transient( $cache_key );

		if ( false === $data ) {
			$res = wp_remote_get( $feed_url, array( 'timeout' => 10 ) );
			if ( is_wp_error( $res ) || 200 !== (int) wp_remote_retrieve_response_code( $res ) ) {
				return new WP_Error( 'machina_youtube_injoignable', 'YouTube n’a pas renvoyé de flux pour cette chaîne. Vérifiez l’adresse ou l’identifiant.', array( 'status' => 502 ) );
			}

			$prev = libxml_use_internal_errors( true );
			$xml  = simplexml_load_string( wp_remote_retrieve_body( $res ) );
			libxml_use_internal_errors( $prev );
			if ( ! $xml ) {
				return new WP_Error( 'machina_youtube_format', 'Le flux YouTube est illisible.', array( 'status' => 502 ) );
			}

			$channel_name = (string) $xml->title;
			$articles     = array();
			foreach ( $xml->entry as $entry ) {
				if ( count( $articles ) >= $limit ) {
					break;
				}
				$yt    = $entry->children( 'http://www.youtube.com/xml/schemas/2015' );
				$media = $entry->children( 'http://search.yahoo.com/mrss/' );
				$id    = (string) $yt->videoId;
				if ( ! preg_match( '/^[\w-]{11}$/', $id ) ) {
					continue;
				}
				$link  = (string) $entry->link->attributes()->href;
				$short = false !== strpos( $link, '/shorts/' );
				$desc  = isset( $media->group ) ? (string) $media->group->description : '';

				$articles[] = array(
					'id'         => $id,
					'type'       => 'youtube',
					'titre'      => (string) $entry->title,
					'extrait'    => wp_trim_words( $desc, 40, '…' ),
					'date'       => gmdate( 'c', strtotime( (string) $entry->published ) ),
					'modifie'    => gmdate( 'c', strtotime( (string) $entry->updated ) ),
					'lien'       => $link,
					'auteur'     => (string) $entry->author->name,
					'image'      => array(
						'url'      => 'https://i.ytimg.com/vi/' . $id . '/maxresdefault.jpg',
						'grande'   => 'https://i.ytimg.com/vi/' . $id . '/maxresdefault.jpg',
						'vignette' => 'https://i.ytimg.com/vi/' . $id . '/mqdefault.jpg',
						'secours'  => 'https://i.ytimg.com/vi/' . $id . '/hqdefault.jpg',
						'alt'      => (string) $entry->title,
						'legende'  => '© ' . (string) $entry->author->name . ' / YouTube',
					),
					'categories' => array(
						array(
							'id'   => 0,
							'nom'  => $short ? 'Short' : 'Vidéo',
							'slug' => $short ? 'short' : 'video',
						),
					),
					'contenu'    => wpautop( esc_html( $desc ) ),
					'video'      => null,
					'youtube'    => array(
						'id'     => $id,
						'format' => $short ? 'vertical' : 'horizontal',
						'embed'  => 'https://www.youtube-nocookie.com/embed/' . $id,
					),
				);
			}

			$data = array(
				'total'    => count( $articles ),
				'pages'    => 1,
				'page'     => 1,
				'source'   => 'youtube',
				'chaine'   => array(
					'nom' => $channel_name,
					'url' => isset( $xml->author->uri ) ? (string) $xml->author->uri : '',
				),
				'articles' => $articles,
			);
			set_transient( $cache_key, $data, 30 * MINUTE_IN_SECONDS );
		}

		$response = rest_ensure_response( $data );
		$response->header( 'Cache-Control', 'public, max-age=600' );
		return $response;
	}

	/**
	 * Transforme ce que l'utilisateur a collé (adresse, @nom, identifiant) en adresse du flux public YouTube.
	 */
	private function youtube_feed_url( $src ) {
		$src  = trim( (string) $src );
		$base = 'https://www.youtube.com/feeds/videos.xml?';

		if ( preg_match( '~(?:list=|^)((?:PL|UU|OL|FL)[\w-]{10,})~', $src, $m ) ) {
			return $base . 'playlist_id=' . rawurlencode( $m[1] );
		}
		if ( preg_match( '~(UC[\w-]{22})~', $src, $m ) ) {
			return $base . 'channel_id=' . $m[1];
		}
		if ( preg_match( '~youtube\.com/user/([\w.-]+)~i', $src, $m ) ) {
			return $base . 'user=' . rawurlencode( $m[1] );
		}
		if ( preg_match( '~@([\w.\-]{3,30})~', $src, $m ) ) {
			$handle = strtolower( $m[1] );
			$key    = self::CACHE_PREFIX . 'ythandle_' . md5( $handle );
			$id     = get_transient( $key );
			if ( false === $id ) {
				$res  = wp_remote_get(
					'https://www.youtube.com/@' . rawurlencode( $handle ),
					array(
						'timeout' => 10,
						'headers' => array(
							'Accept-Language' => 'fr-FR,fr;q=0.9',
							'Cookie'          => 'CONSENT=YES+cb; SOCS=CAI',
						),
					)
				);
				$body = is_wp_error( $res ) ? '' : wp_remote_retrieve_body( $res );
				$id   = '';
				if ( preg_match( '~"(?:channelId|externalId)":"(UC[\w-]{22})"~', $body, $mm ) || preg_match( '~youtube\.com/channel/(UC[\w-]{22})~', $body, $mm ) ) {
					$id = $mm[1];
				}
				set_transient( $key, $id, $id ? WEEK_IN_SECONDS : HOUR_IN_SECONDS );
			}
			if ( $id ) {
				return $base . 'channel_id=' . $id;
			}
			return new WP_Error( 'machina_youtube_nom', 'Impossible de retrouver la chaîne @' . $handle . '. Utilisez son identifiant (commence par UC…), visible dans YouTube : chaîne > À propos > Partager la chaîne > Copier l’ID de la chaîne.', array( 'status' => 404 ) );
		}

		return new WP_Error( 'machina_youtube_adresse', 'Adresse YouTube non reconnue. Collez l’adresse de la chaîne (youtube.com/@nom), son identifiant UC… ou l’adresse d’une playlist.', array( 'status' => 400 ) );
	}

	private function find_term( $value, $taxonomy ) {
		$term = ctype_digit( (string) $value )
			? get_term( (int) $value, $taxonomy )
			: get_term_by( 'slug', $value, $taxonomy );
		return ( $term && ! is_wp_error( $term ) ) ? $term : null;
	}

	private function format_post( WP_Post $post, $with_content ) {
		$thumb_id = get_post_thumbnail_id( $post );
		$image    = null;
		if ( $thumb_id ) {
			$full  = wp_get_attachment_image_src( $thumb_id, 'full' );
			$large = wp_get_attachment_image_src( $thumb_id, 'large' );
			$small = wp_get_attachment_image_src( $thumb_id, 'medium' );
			if ( $full ) {
				$image = array(
					'url'     => $full[0],
					'largeur' => (int) $full[1],
					'hauteur' => (int) $full[2],
					'grande'  => $large ? $large[0] : $full[0],
					'vignette'=> $small ? $small[0] : $full[0],
					'alt'     => (string) get_post_meta( $thumb_id, '_wp_attachment_image_alt', true ),
					'legende' => wp_strip_all_tags( (string) wp_get_attachment_caption( $thumb_id ) ),
				);
			}
		}

		$categories = array();
		foreach ( (array) get_the_category( $post->ID ) as $cat ) {
			$categories[] = array(
				'id'   => (int) $cat->term_id,
				'nom'  => wp_specialchars_decode( $cat->name, ENT_QUOTES ),
				'slug' => $cat->slug,
			);
		}

		$item = array(
			'id'         => (int) $post->ID,
			'type'       => $post->post_type,
			'titre'      => wp_specialchars_decode( get_the_title( $post ), ENT_QUOTES ),
			'extrait'    => wp_specialchars_decode( wp_strip_all_tags( get_the_excerpt( $post ) ), ENT_QUOTES ),
			'date'       => get_post_time( 'c', true, $post ),
			'modifie'    => get_post_modified_time( 'c', true, $post ),
			'lien'       => get_permalink( $post ),
			'auteur'     => get_the_author_meta( 'display_name', $post->post_author ),
			'image'      => $image,
			'categories' => $categories,
		);

		if ( $with_content ) {
			$item['contenu'] = apply_filters( 'the_content', $post->post_content ); // phpcs:ignore WordPress.NamingConventions.PrefixAllGlobals.NonPrefixedHooknameFound
		}

		// Première vidéo de l'article (bloc Vidéo, fichier de la médiathèque) pour le flux vertical.
		$item['video'] = null;
		if ( preg_match( '/<(?:video|source)[^>]+src=["\']([^"\']+\.(?:mp4|m4v|mov|webm)[^"\']*)["\']/i', $post->post_content, $m ) ) {
			$item['video'] = esc_url_raw( $m[1] );
		}

		// Champs ACF exposés si l'extension Advanced Custom Fields est active.
		if ( function_exists( 'get_fields' ) ) {
			$fields = get_fields( $post->ID );
			if ( is_array( $fields ) && $fields ) {
				$item['champs'] = $fields;
			}
		}

		/**
		 * Permet d'ajouter ou de retirer des champs d'un article dans le flux Machina.
		 *
		 * @param array   $item Données de l'article.
		 * @param WP_Post $post Article.
		 */
		return apply_filters( 'machina_flux_article', $item, $post );
	}
}
