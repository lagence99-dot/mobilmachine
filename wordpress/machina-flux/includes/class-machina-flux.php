<?php
/**
 * Classe principale : démarrage et catalogue des flux.
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

class Machina_Flux {

	private static $instance = null;

	public static function instance() {
		if ( null === self::$instance ) {
			self::$instance = new self();
		}
		return self::$instance;
	}

	private function __construct() {
		add_action( 'init', array( $this, 'load_textdomain' ) );
		Machina_Flux_Rest::instance();
		if ( is_admin() ) {
			Machina_Flux_Admin::instance();
		}
	}

	public function load_textdomain() {
		load_plugin_textdomain( 'machina-flux', false, basename( MACHINA_FLUX_PATH ) . '/languages' );
	}

	public static function activate() {
		update_option( 'machina_flux_version', MACHINA_FLUX_VERSION, false );
	}

	public static function deactivate() {
		// Les données sont conservées ; la suppression se fait dans uninstall.php.
	}

	/**
	 * Types de contenu publics exposés dans l'API REST (articles, pages, types personnalisés).
	 *
	 * @return WP_Post_Type[]
	 */
	public static function post_types() {
		$types = get_post_types(
			array(
				'public'       => true,
				'show_in_rest' => true,
			),
			'objects'
		);
		unset( $types['attachment'] );
		return $types;
	}

	/**
	 * Adresse du flux Machina simplifié.
	 */
	public static function machina_url( array $args = array() ) {
		return add_query_arg( $args, rest_url( MACHINA_FLUX_NS . '/articles' ) );
	}

	/**
	 * Adresse du flux REST natif de WordPress pour un type de contenu.
	 */
	public static function wp_rest_url( $post_type, array $args = array() ) {
		$obj  = get_post_type_object( $post_type );
		$base = ( $obj && ! empty( $obj->rest_base ) ) ? $obj->rest_base : $post_type;
		$ns   = ( $obj && ! empty( $obj->rest_namespace ) ) ? $obj->rest_namespace : 'wp/v2';
		return add_query_arg( array_merge( $args, array( '_embed' => '1' ) ), rest_url( $ns . '/' . $base ) );
	}

	/**
	 * Image à la une de l'article le plus récent d'une catégorie (vignettes de la mosaïque).
	 */
	public static function category_image( $term_id ) {
		$ids = get_posts(
			array(
				'category'         => (int) $term_id,
				'numberposts'      => 1,
				'post_status'      => 'publish',
				'meta_key'         => '_thumbnail_id', // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_key
				'fields'           => 'ids',
				'no_found_rows'    => true,
				'suppress_filters' => false,
			)
		);
		if ( ! $ids ) {
			return null;
		}
		$src = wp_get_attachment_image_src( get_post_thumbnail_id( $ids[0] ), 'large' );
		return $src ? $src[0] : null;
	}

	/**
	 * Catalogue complet des flux du site, mis en cache jusqu'au prochain changement de contenu.
	 */
	public static function catalogue() {
		$key    = 'machina_flux_catalogue_' . md5( wp_cache_get_last_changed( 'posts' ) . wp_cache_get_last_changed( 'terms' ) . home_url() );
		$cached = get_transient( $key );
		if ( false !== $cached ) {
			return $cached;
		}
		$out = self::build_catalogue();
		set_transient( $key, $out, HOUR_IN_SECONDS );
		return $out;
	}

	private static function build_catalogue() {
		$out = array(
			'site'          => array(
				'nom'     => wp_specialchars_decode( get_bloginfo( 'name' ), ENT_QUOTES ),
				'url'     => home_url( '/' ),
				'langue'  => get_bloginfo( 'language' ),
				'https'   => is_ssl() || 0 === strpos( home_url(), 'https://' ),
			),
			'catalogue'     => rest_url( MACHINA_FLUX_NS . '/flux' ),
			'categories'    => array(),
			'typesContenu'  => array(),
			'etiquettes'    => array(),
		);

		$cats = get_categories(
			array(
				'hide_empty' => false,
				'orderby'    => 'name',
			)
		);
		foreach ( $cats as $cat ) {
			$out['categories'][] = array(
				'id'      => (int) $cat->term_id,
				'nom'     => wp_specialchars_decode( $cat->name, ENT_QUOTES ),
				'slug'    => $cat->slug,
				'parent'  => (int) $cat->parent,
				'nombre'  => (int) $cat->count,
				'image'   => $cat->count ? self::category_image( $cat->term_id ) : null,
				'machina' => self::machina_url( array( 'categorie' => $cat->slug ) ),
				'wpRest'  => self::wp_rest_url( 'post', array( 'categories' => $cat->term_id ) ),
				'rss'     => get_category_feed_link( $cat->term_id ),
			);
		}

		foreach ( self::post_types() as $type ) {
			$count                   = wp_count_posts( $type->name );
			$out['typesContenu'][] = array(
				'nom'     => wp_specialchars_decode( $type->labels->name, ENT_QUOTES ),
				'slug'    => $type->name,
				'nombre'  => isset( $count->publish ) ? (int) $count->publish : 0,
				'machina' => self::machina_url( array( 'type' => $type->name ) ),
				'wpRest'  => self::wp_rest_url( $type->name ),
				'rss'     => 'page' === $type->name ? null : add_query_arg( 'post_type', $type->name, get_feed_link() ),
			);
		}

		$tags = get_tags(
			array(
				'hide_empty' => true,
				'orderby'    => 'count',
				'order'      => 'DESC',
				'number'     => 100,
			)
		);
		if ( is_array( $tags ) ) {
			foreach ( $tags as $tag ) {
				$out['etiquettes'][] = array(
					'id'      => (int) $tag->term_id,
					'nom'     => wp_specialchars_decode( $tag->name, ENT_QUOTES ),
					'slug'    => $tag->slug,
					'nombre'  => (int) $tag->count,
					'machina' => self::machina_url( array( 'etiquette' => $tag->slug ) ),
					'wpRest'  => self::wp_rest_url( 'post', array( 'tags' => $tag->term_id ) ),
					'rss'     => get_tag_feed_link( $tag->term_id ),
				);
			}
		}

		return $out;
	}
}
