<?php
/**
 * Plugin Name: Blueberry REST API
 * Description: Headless REST API for TakovoBerry plantation management.
 * Version: 0.1.5
 * Author: TakovoBerry
 */

declare(strict_types=1);

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

define( 'BLUEBERRY_PLUGIN_FILE', __FILE__ );

define( 'BLUEBERRY_PLUGIN_DIR', __DIR__ );

$autoload = BLUEBERRY_PLUGIN_DIR . '/vendor/autoload.php';
if ( file_exists( $autoload ) ) {
	require_once $autoload;
}

if ( class_exists( 'Blueberry\\Plugin' ) ) {
	Blueberry\Plugin::init();
}
