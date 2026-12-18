<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Rest\TimelineController;
use Blueberry\Support\Jwt;
use Blueberry\Tests\Support\FakePlantation;
use Blueberry\Tests\Support\FakeSapAnalysis;
use Blueberry\Tests\Support\FakeSoilAnalysis;
use Blueberry\Tests\Support\FakeVisit;
use Blueberry\Tests\Support\FakeWaterAnalysis;
use PHPUnit\Framework\TestCase;
use WP_REST_Request;

final class TimelineTest extends TestCase {

	protected function setUp(): void {
		parent::setUp();
		FakePlantation::$data    = array();
		FakeVisit::$data         = array();
		FakeWaterAnalysis::$data = array();
		FakeSoilAnalysis::$data  = array();
		FakeSapAnalysis::$data   = array();

		TimelineController::$plantationModel    = FakePlantation::class;
		TimelineController::$visitModel         = FakeVisit::class;
		TimelineController::$waterAnalysisModel = FakeWaterAnalysis::class;
		TimelineController::$soilAnalysisModel  = FakeSoilAnalysis::class;
		TimelineController::$sapAnalysisModel   = FakeSapAnalysis::class;
	}

	public function test_timeline_is_sorted_by_date_desc(): void {
		FakePlantation::$data    = array(
			array(
				'id'      => 1,
				'wp_user' => 10,
			),
		);
		FakeVisit::$data         = array(
			array(
				'id'            => 1,
				'plantation_id' => 1,
				'wp_user'       => 10,
				'date'          => '2026-01-05',
				'phenophase'    => 'Bud',
			),
		);
		FakeWaterAnalysis::$data = array(
			array(
				'id'            => 2,
				'plantation_id' => 1,
				'wp_user'       => 10,
				'date'          => '2026-01-10',
				'url'           => 'https://example.com/water.pdf',
			),
		);
		FakeSoilAnalysis::$data  = array(
			array(
				'id'            => 3,
				'plantation_id' => 1,
				'wp_user'       => 10,
				'date'          => '2025-12-31',
				'url'           => 'https://example.com/soil.pdf',
			),
		);
		FakeSapAnalysis::$data   = array(
			array(
				'id'            => 4,
				'plantation_id' => 1,
				'wp_user'       => 10,
				'date'          => '2026-01-02',
				'url'           => 'https://example.com/sap.pdf',
			),
		);

		$request = new WP_REST_Request();
		$request->set_header( 'authorization', 'Bearer ' . Jwt::issue( 10 )['token'] );
		$request['plantation_id'] = 1;

		$events = TimelineController::timeline( $request );

		$this->assertIsArray( $events );
		$this->assertSame( 'water_analysis', $events[0]['type'] );
		$this->assertSame( '2026-01-10', $events[0]['date'] );
		$this->assertSame( 'visit', $events[1]['type'] );
	}
}
