<?php
/**
 * Plugin Name: WP Performance Monitor
 * Description: REST API endpoints for WordPress performance diagnostics. Drop into wp-content/mu-plugins/.
 * Version:     1.0.0
 * Author:      Claude Code (wp-dev plugin)
 * License:     MIT
 *
 * @package WP_Perf_Monitor
 * @since   1.0.0
 */

defined( 'ABSPATH' ) || exit;

/**
 * Registers performance monitoring REST API endpoints.
 *
 * All endpoints require `manage_options` capability.
 *
 * @since 1.0.0
 */
add_action( 'rest_api_init', function (): void {

	$namespace = 'wp-perf/v1';

	$admin_permission = function (): bool {
		return current_user_can( 'manage_options' );
	};

	// ── Overview ─────────────────────────────────────────────────────────────

	register_rest_route( $namespace, '/overview', [
		'methods'             => 'GET',
		'callback'            => 'wp_perf_overview',
		'permission_callback' => $admin_permission,
	] );

	// ── Queries ──────────────────────────────────────────────────────────────

	register_rest_route( $namespace, '/queries', [
		'methods'             => 'GET',
		'callback'            => 'wp_perf_queries',
		'permission_callback' => $admin_permission,
	] );

	// ── Autoload ─────────────────────────────────────────────────────────────

	register_rest_route( $namespace, '/autoload', [
		'methods'             => 'GET',
		'callback'            => 'wp_perf_autoload',
		'permission_callback' => $admin_permission,
	] );

	// ── Transients ───────────────────────────────────────────────────────────

	register_rest_route( $namespace, '/transients', [
		'methods'             => 'GET',
		'callback'            => 'wp_perf_transients',
		'permission_callback' => $admin_permission,
	] );

	// ── Hooks ────────────────────────────────────────────────────────────────

	register_rest_route( $namespace, '/hooks', [
		'methods'             => 'GET',
		'callback'            => 'wp_perf_hooks',
		'permission_callback' => $admin_permission,
	] );
} );

/**
 * Returns a system overview snapshot.
 *
 * @since 1.0.0
 * @return WP_REST_Response
 */
function wp_perf_overview(): WP_REST_Response {
	global $wpdb;

	$object_cache_active = wp_using_ext_object_cache();
	$object_cache_type   = 'none';
	if ( $object_cache_active ) {
		if ( class_exists( 'Redis' ) || class_exists( 'Predis\Client' ) ) {
			$object_cache_type = 'redis';
		} elseif ( class_exists( 'Memcached' ) || class_exists( 'Memcache' ) ) {
			$object_cache_type = 'memcached';
		} else {
			$object_cache_type = 'unknown';
		}
	}

	$autoload_size = $wpdb->get_var(
		"SELECT SUM(LENGTH(option_value)) FROM {$wpdb->options} WHERE autoload = 'yes'"
	);

	$option_count = $wpdb->get_var(
		"SELECT COUNT(*) FROM {$wpdb->options} WHERE autoload = 'yes'"
	);

	$active_plugins = count( get_option( 'active_plugins', [] ) );

	$data = [
		'wordpress_version' => get_bloginfo( 'version' ),
		'php_version'       => PHP_VERSION,
		'mysql_version'     => $wpdb->db_version(),
		'memory_limit'      => WP_MEMORY_LIMIT,
		'max_memory_limit'  => defined( 'WP_MAX_MEMORY_LIMIT' ) ? WP_MAX_MEMORY_LIMIT : '256M',
		'object_cache'      => [
			'active' => $object_cache_active,
			'type'   => $object_cache_type,
		],
		'autoload'          => [
			'total_size_bytes' => (int) $autoload_size,
			'total_size_human' => size_format( (int) $autoload_size ),
			'option_count'     => (int) $option_count,
		],
		'active_plugins'    => $active_plugins,
		'woocommerce'       => class_exists( 'WooCommerce' ) ? WC()->version : null,
		'savequeries'       => defined( 'SAVEQUERIES' ) && SAVEQUERIES,
	];

	return new WP_REST_Response( $data, 200 );
}

/**
 * Returns query analysis data.
 *
 * Requires SAVEQUERIES to be enabled in wp-config.php for full data.
 *
 * @since 1.0.0
 * @return WP_REST_Response
 */
function wp_perf_queries(): WP_REST_Response {
	global $wpdb;

	if ( ! defined( 'SAVEQUERIES' ) || ! SAVEQUERIES ) {
		return new WP_REST_Response( [
			'error'   => 'SAVEQUERIES is not enabled.',
			'message' => "Add `define( 'SAVEQUERIES', true );` to wp-config.php (development only).",
		], 200 );
	}

	$queries      = $wpdb->queries ?? [];
	$total        = count( $queries );
	$total_time   = 0;
	$seen         = [];
	$duplicates   = [];
	$by_component = [];

	foreach ( $queries as $q ) {
		[ $sql, $elapsed, $caller ] = $q;
		$total_time += $elapsed;

		// Track duplicates.
		$normalized = preg_replace( '/\s+/', ' ', trim( $sql ) );
		if ( isset( $seen[ $normalized ] ) ) {
			$duplicates[ $normalized ] = ( $duplicates[ $normalized ] ?? 1 ) + 1;
		}
		$seen[ $normalized ] = true;

		// Group by component.
		$component = wp_perf_identify_component( $caller );
		if ( ! isset( $by_component[ $component ] ) ) {
			$by_component[ $component ] = [ 'count' => 0, 'time' => 0 ];
		}
		$by_component[ $component ]['count']++;
		$by_component[ $component ]['time'] += $elapsed;
	}

	// Sort by time desc for slowest queries.
	usort( $queries, function ( array $a, array $b ): int {
		return $b[1] <=> $a[1];
	} );

	$slowest = array_map( function ( array $q ): array {
		return [
			'sql'     => substr( $q[0], 0, 500 ),
			'time_ms' => round( $q[1] * 1000, 2 ),
			'caller'  => $q[2],
		];
	}, array_slice( $queries, 0, 10 ) );

	arsort( $by_component );

	$data = [
		'total_queries'    => $total,
		'total_time_ms'    => round( $total_time * 1000, 2 ),
		'slowest'          => $slowest,
		'duplicate_count'  => count( $duplicates ),
		'duplicates'       => array_map( function ( string $sql, int $count ): array {
			return [ 'sql' => substr( $sql, 0, 300 ), 'count' => $count ];
		}, array_keys( array_slice( $duplicates, 0, 10, true ) ), array_slice( $duplicates, 0, 10 ) ),
		'by_component'     => $by_component,
	];

	return new WP_REST_Response( $data, 200 );
}

/**
 * Returns autoloaded options analysis.
 *
 * @since 1.0.0
 * @return WP_REST_Response
 */
function wp_perf_autoload(): WP_REST_Response {
	global $wpdb;

	$total_size = (int) $wpdb->get_var(
		"SELECT SUM(LENGTH(option_value)) FROM {$wpdb->options} WHERE autoload = 'yes'"
	);

	$largest = $wpdb->get_results(
		"SELECT option_name, LENGTH(option_value) AS size_bytes
		 FROM {$wpdb->options}
		 WHERE autoload = 'yes'
		 ORDER BY size_bytes DESC
		 LIMIT 20"
	);

	$autoloaded_transients = $wpdb->get_results(
		"SELECT option_name, LENGTH(option_value) AS size_bytes
		 FROM {$wpdb->options}
		 WHERE autoload = 'yes' AND option_name LIKE '_transient_%'
		 ORDER BY size_bytes DESC
		 LIMIT 10"
	);

	$status = 'healthy';
	if ( $total_size > 1048576 ) {
		$status = 'critical';
	} elseif ( $total_size > 524288 ) {
		$status = 'concerning';
	}

	$data = [
		'total_size_bytes' => $total_size,
		'total_size_human' => size_format( $total_size ),
		'status'           => $status,
		'largest_options'  => array_map( function ( object $row ): array {
			return [
				'name'       => $row->option_name,
				'size_bytes' => (int) $row->size_bytes,
				'size_human' => size_format( (int) $row->size_bytes ),
			];
		}, $largest ),
		'autoloaded_transients' => array_map( function ( object $row ): array {
			return [
				'name'       => $row->option_name,
				'size_bytes' => (int) $row->size_bytes,
			];
		}, $autoloaded_transients ),
	];

	return new WP_REST_Response( $data, 200 );
}

/**
 * Returns transient analysis.
 *
 * @since 1.0.0
 * @return WP_REST_Response
 */
function wp_perf_transients(): WP_REST_Response {
	global $wpdb;

	$total = (int) $wpdb->get_var(
		"SELECT COUNT(*) FROM {$wpdb->options} WHERE option_name LIKE '_transient_%' AND option_name NOT LIKE '_transient_timeout_%'"
	);

	$expired = (int) $wpdb->get_var( $wpdb->prepare(
		"SELECT COUNT(*)
		 FROM {$wpdb->options} a
		 INNER JOIN {$wpdb->options} b ON b.option_name = CONCAT('_transient_timeout_', SUBSTRING(a.option_name, 12))
		 WHERE a.option_name LIKE %s AND b.option_value < %d",
		$wpdb->esc_like( '_transient_' ) . '%',
		time()
	) );

	$total_size = (int) $wpdb->get_var(
		"SELECT SUM(LENGTH(option_value)) FROM {$wpdb->options} WHERE option_name LIKE '_transient_%'"
	);

	$largest = $wpdb->get_results(
		"SELECT option_name, LENGTH(option_value) AS size_bytes
		 FROM {$wpdb->options}
		 WHERE option_name LIKE '_transient_%' AND option_name NOT LIKE '_transient_timeout_%'
		 ORDER BY size_bytes DESC
		 LIMIT 10"
	);

	$data = [
		'total_count'      => $total,
		'expired_count'    => $expired,
		'total_size_bytes' => $total_size,
		'total_size_human' => size_format( $total_size ),
		'largest'          => array_map( function ( object $row ): array {
			$name = $row->option_name;
			// Strip _transient_ prefix for readability.
			if ( 0 === strpos( $name, '_transient_' ) ) {
				$name = substr( $name, 11 );
			}
			return [
				'name'       => $name,
				'size_bytes' => (int) $row->size_bytes,
				'size_human' => size_format( (int) $row->size_bytes ),
			];
		}, $largest ),
	];

	return new WP_REST_Response( $data, 200 );
}

/**
 * Returns hook profiling data.
 *
 * Provides callback counts per hook. Timing data requires Query Monitor or
 * a profiling plugin — this endpoint gives structural analysis.
 *
 * @since 1.0.0
 * @return WP_REST_Response
 */
function wp_perf_hooks(): WP_REST_Response {
	global $wp_filter;

	$hook_data = [];

	foreach ( $wp_filter as $tag => $hook ) {
		$callback_count = 0;
		$callbacks      = [];

		foreach ( $hook->callbacks as $priority => $funcs ) {
			foreach ( $funcs as $func ) {
				$callback_count++;
				$name = wp_perf_get_callback_name( $func['function'] );
				$callbacks[] = [
					'name'     => $name,
					'priority' => $priority,
				];
			}
		}

		if ( $callback_count > 0 ) {
			$hook_data[ $tag ] = [
				'callback_count' => $callback_count,
				'callbacks'      => $callbacks,
			];
		}
	}

	// Sort by callback count descending.
	uasort( $hook_data, function ( array $a, array $b ): int {
		return $b['callback_count'] <=> $a['callback_count'];
	} );

	// Return top 30 heaviest hooks.
	$top_hooks = array_slice( $hook_data, 0, 30, true );

	// Identify init/plugins_loaded/wp_loaded callback counts.
	$early_hooks = [];
	foreach ( [ 'plugins_loaded', 'init', 'wp_loaded', 'admin_init' ] as $hook_name ) {
		if ( isset( $hook_data[ $hook_name ] ) ) {
			$early_hooks[ $hook_name ] = $hook_data[ $hook_name ]['callback_count'];
		}
	}

	$data = [
		'total_hooks'      => count( $hook_data ),
		'total_callbacks'  => array_sum( array_column( $hook_data, 'callback_count' ) ),
		'early_hook_load'  => $early_hooks,
		'heaviest_hooks'   => $top_hooks,
	];

	return new WP_REST_Response( $data, 200 );
}

/**
 * Identifies which plugin, theme, or core component initiated a query.
 *
 * @since 1.0.0
 *
 * @param string $caller The caller trace string from SAVEQUERIES.
 * @return string Component name.
 */
function wp_perf_identify_component( string $caller ): string {
	if ( preg_match( '#wp-content/plugins/([^/]+)#', $caller, $m ) ) {
		return 'plugin:' . $m[1];
	}
	if ( preg_match( '#wp-content/themes/([^/]+)#', $caller, $m ) ) {
		return 'theme:' . $m[1];
	}
	if ( preg_match( '#wp-content/mu-plugins/([^/]+)#', $caller, $m ) ) {
		return 'mu-plugin:' . $m[1];
	}
	if ( str_contains( $caller, 'wp-includes' ) || str_contains( $caller, 'wp-admin' ) ) {
		return 'core';
	}
	return 'unknown';
}

/**
 * Extracts a human-readable name from a callback reference.
 *
 * @since 1.0.0
 *
 * @param mixed $callback The callback (string, array, or Closure).
 * @return string Human-readable callback name.
 */
function wp_perf_get_callback_name( $callback ): string {
	if ( is_string( $callback ) ) {
		return $callback;
	}
	if ( is_array( $callback ) && count( $callback ) === 2 ) {
		$class  = is_object( $callback[0] ) ? get_class( $callback[0] ) : (string) $callback[0];
		$method = $callback[1];
		return $class . '::' . $method;
	}
	if ( $callback instanceof Closure ) {
		$ref  = new ReflectionFunction( $callback );
		$file = $ref->getFileName();
		$line = $ref->getStartLine();
		if ( $file ) {
			// Shorten to relative path.
			$file = str_replace( ABSPATH, '', $file );
			return "Closure@{$file}:{$line}";
		}
		return 'Closure';
	}
	return 'unknown';
}
