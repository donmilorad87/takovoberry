<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Rest\EmailController;
use Blueberry\Support\Jwt;
use Blueberry\Tests\Support\FakePlantation;
use PHPUnit\Framework\TestCase;
use WP_REST_Request;

final class EmailControllerTest extends TestCase {

	protected function setUp(): void {
		parent::setUp();
		$GLOBALS['transients']            = array();
		$GLOBALS['deleted_users']         = array();
		FakePlantation::$data             = array();
		EmailController::$plantationModel = FakePlantation::class;
	}

	/** @dataProvider endpoints */
	public function test_rejects_an_invalid_recipient( string $method ): void {
		$result = EmailController::$method( $this->request( array( 'to' => 'not-an-email' ) ) );

		$this->assertSame( 'invalid_email', $result->get_error_code() );
		$this->assertSame( 400, $result->get_error_data()['status'] );
	}

	/** @dataProvider endpoints */
	public function test_rejects_an_empty_payload( string $method ): void {
		$result = EmailController::$method( $this->request( array( 'to' => 'a@example.org' ) ) );

		$this->assertSame( 'invalid_payload', $result->get_error_code() );
	}

	/** @dataProvider endpoints */
	public function test_a_user_may_send_twenty_reports_per_hour( string $method ): void {
		for ( $call = 0; $call < 20; $call++ ) {
			$result = EmailController::$method( $this->request( array( 'to' => 'a@example.org' ) ) );
			$this->assertSame( 'invalid_payload', $result->get_error_code() );
		}

		$result = EmailController::$method( $this->request( array( 'to' => 'a@example.org' ) ) );

		$this->assertSame( 'too_many_requests', $result->get_error_code() );
		$this->assertSame( 429, $result->get_error_data()['status'] );
	}

	public function test_rejects_a_plantation_of_another_user(): void {
		FakePlantation::$data = array(
			array(
				'id'      => 3,
				'wp_user' => 99,
				'name'    => 'Not mine',
			),
		);

		$result = EmailController::send_visits(
			$this->request(
				array(
					'to'            => 'a@example.org',
					'plantation_id' => 3,
				)
			)
		);

		$this->assertSame( 'plantation_not_found', $result->get_error_code() );
	}

	public static function endpoints(): array {
		return array( array( 'send_visits' ), array( 'send_infrastructure' ), array( 'send_analyses' ), array( 'send_timeline' ) );
	}

	private function request( array $body ): WP_REST_Request {
		$request = new WP_REST_Request();
		$request->set_header( 'authorization', 'Bearer ' . Jwt::issue( 10 )['token'] );
		$request->set_json_params( $body );
		return $request;
	}
}
