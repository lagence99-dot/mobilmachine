<?php
/**
 * Plugin Name:       Machina Flux
 * Plugin URI:        https://github.com/
 * Description:       Liste tous les flux JSON et RSS du site (par catégorie, type de contenu et étiquette) et fournit un flux JSON simplifié pour les applications mobiles créées avec Machina Studio.
 * Version:           0.2.1
 * Requires at least: 6.0
 * Requires PHP:      7.4
 * Author:            Machina
 * License:           GPL-2.0-or-later
 * License URI:       https://www.gnu.org/licenses/gpl-2.0.html
 * Text Domain:       machina-flux
 * Domain Path:       /languages
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

define( 'MACHINA_FLUX_VERSION', '0.2.1' );
define( 'MACHINA_FLUX_PATH', plugin_dir_path( __FILE__ ) );
define( 'MACHINA_FLUX_URL', plugin_dir_url( __FILE__ ) );
define( 'MACHINA_FLUX_NS', 'machina/v1' );

require_once MACHINA_FLUX_PATH . 'includes/class-machina-flux.php';
require_once MACHINA_FLUX_PATH . 'includes/class-machina-flux-rest.php';
require_once MACHINA_FLUX_PATH . 'includes/class-machina-flux-admin.php';

register_activation_hook( __FILE__, array( 'Machina_Flux', 'activate' ) );
register_deactivation_hook( __FILE__, array( 'Machina_Flux', 'deactivate' ) );

add_action( 'plugins_loaded', array( 'Machina_Flux', 'instance' ) );
