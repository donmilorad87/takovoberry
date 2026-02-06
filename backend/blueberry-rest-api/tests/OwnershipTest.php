<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Rest\ResourceController;
use Blueberry\Support\Jwt;
use Blueberry\Tests\Support\FakePlantation;
use Blueberry\Tests\Support\FakeVisit;
use PHPUnit\Framework\TestCase;
use WP_Error;
use WP_REST_Request;

final class OwnershipTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        FakePlantation::$data = [];
        FakeVisit::$data = [];
    }

    public function test_index_rejects_unknown_plantation(): void
    {
        FakePlantation::$data = [
            ['id' => 1, 'wp_user' => 10],
        ];

        $request = new WP_REST_Request();
        $request->set_header('authorization', 'Bearer ' . Jwt::issue(10)['token']);
        $request['plantation_id'] = 999;

        $result = TestVisitController::index($request);

        $this->assertInstanceOf(WP_Error::class, $result);
        $this->assertSame('plantation_not_found', $result->get_error_code());
    }

    public function test_index_returns_items_for_owned_plantation(): void
    {
        FakePlantation::$data = [
            ['id' => 1, 'wp_user' => 10],
        ];
        FakeVisit::$data = [
            ['id' => 5, 'plantation_id' => 1, 'wp_user' => 10, 'date' => '2026-01-10'],
        ];

        $request = new WP_REST_Request();
        $request->set_header('authorization', 'Bearer ' . Jwt::issue(10)['token']);
        $request['plantation_id'] = 1;

        $result = TestVisitController::index($request);

        $this->assertIsArray($result);
        $this->assertCount(1, $result);
        $this->assertSame(5, $result[0]['id']);
    }
}

final class TestVisitController extends ResourceController
{
    protected static string $model = FakeVisit::class;
    protected static string $plantationModel = FakePlantation::class;
    protected static ?string $plantationParam = 'plantation_id';
    protected static array $fillable = ['date'];
}
