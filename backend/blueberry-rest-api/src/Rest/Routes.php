<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use WP_Error;
use WP_REST_Request;

final class Routes {

	private const NAMESPACE = 'blueberry/v1';

	/**
	 * Register all REST routes for the plugin.
	 */
	public static function register(): void {
		register_rest_route(
			self::NAMESPACE,
			'/login',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( AuthController::class, 'login' ), 'login' ),
				'permission_callback' => '__return_true',
			)
		);

		register_rest_route(
			self::NAMESPACE,
			'/me',
			array(
				'methods'             => 'GET',
				'callback'            => self::wrap( array( AuthController::class, 'me' ), 'me' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);

		self::register_crud( '/plantations', '/plantations/(?P<id>\\d+)', PlantationController::class );
		self::register_crud( '/todos', '/todos/(?P<id>\\d+)', TodoController::class );

		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/visits', '/visits/(?P<id>\\d+)', VisitController::class );
		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/infrastructure', '/infrastructure/(?P<id>\\d+)', InfrastructureController::class );
		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/transactions', '/transactions/(?P<id>\\d+)', TransactionController::class );
		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/water-analyses', '/water-analyses/(?P<id>\\d+)', WaterAnalysisController::class );
		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/soil-analyses', '/soil-analyses/(?P<id>\\d+)', SoilAnalysisController::class );
		self::register_nested( '/plantations/(?P<plantation_id>\\d+)/sap-analyses', '/sap-analyses/(?P<id>\\d+)', SapAnalysisController::class );

		register_rest_route(
			self::NAMESPACE,
			'/plantations/(?P<plantation_id>\\d+)/timeline',
			array(
				'methods'             => 'GET',
				'callback'            => self::wrap( array( TimelineController::class, 'timeline' ), 'timeline' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);

		register_rest_route(
			self::NAMESPACE,
			'/emails/visits',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( EmailController::class, 'send_visits' ), 'emails/visits' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			'/emails/infrastructure',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( EmailController::class, 'send_infrastructure' ), 'emails/infrastructure' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			'/emails/analyses',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( EmailController::class, 'send_analyses' ), 'emails/analyses' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			'/emails/timeline',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( EmailController::class, 'send_timeline' ), 'emails/timeline' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);

		register_rest_route(
			self::NAMESPACE,
			'/media',
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( MediaController::class, 'upload' ), 'media' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
	}

	private static function register_crud( string $collection, string $single, string $controller ): void {
		register_rest_route(
			self::NAMESPACE,
			$collection,
			array(
				'methods'             => 'GET',
				'callback'            => self::wrap( array( $controller, 'index' ), $collection . ' GET' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			$collection,
			array(
				'methods'             => 'POST',
				'callback'            => self::wrap( array( $controller, 'store' ), $collection . ' POST' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			$single,
			array(
				'methods'             => 'GET',
				'callback'            => self::wrap( array( $controller, 'show' ), $single . ' GET' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			$single,
			array(
				'methods'             => 'PUT',
				'callback'            => self::wrap( array( $controller, 'update' ), $single . ' PUT' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
		register_rest_route(
			self::NAMESPACE,
			$single,
			array(
				'methods'             => 'DELETE',
				'callback'            => self::wrap( array( $controller, 'destroy' ), $single . ' DELETE' ),
				'permission_callback' => array( Auth::class, 'require_jwt' ),
			)
		);
	}

	private static function register_nested( string $collection, string $single, string $controller ): void {
		self::register_crud( $collection, $single, $controller );
	}

	/**
	 * Wrap a route callback with exception logging.
	 */
	private static function wrap( callable $handler, string $label ): callable {
		return static function ( WP_REST_Request $request ) use ( $handler, $label ) {
			try {
				return call_user_func( $handler, $request );
			} catch ( \Throwable $error ) {
				$meta    = array(
					'route'  => $request->get_route(),
					'method' => $request->get_method(),
					'label'  => $label,
				);
				$context = function_exists( 'wp_json_encode' ) ? wp_json_encode( $meta ) : json_encode( $meta );
				error_log( '[Blueberry Route] ' . $error->getMessage() . ' ' . ( is_string( $context ) ? $context : '' ) );
				error_log( $error->getTraceAsString() );
				return new WP_Error( 'server_error', 'Unexpected server error.', array( 'status' => 500 ) );
			}
		};
	}
}
