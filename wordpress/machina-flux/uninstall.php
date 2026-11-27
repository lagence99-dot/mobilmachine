<?php
/**
 * Exécuté uniquement quand l'extension est supprimée depuis l'admin.
 */

if ( ! defined( 'WP_UNINSTALL_PLUGIN' ) ) {
	exit;
}

delete_option( 'machina_flux_version' );

// Supprime les réponses mises en cache par le flux Machina.
global $wpdb;
$wpdb->query( // phpcs:ignore WordPress.DB.DirectDatabaseQuery
	$wpdb->prepare(
		"DELETE FROM {$wpdb->options} WHERE option_name LIKE %s OR option_name LIKE %s",
		$wpdb->esc_like( '_transient_machina_flux_' ) . '%',
		$wpdb->esc_like( '_transient_timeout_machina_flux_' ) . '%'
	)
);
