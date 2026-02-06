<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Rest\Auth;
use Blueberry\Support\Jwt;
use PHPUnit\Framework\TestCase;
use WP_Error;
use WP_REST_Request;

final class AuthTest extends TestCase
{
    public function test_user_id_from_request_returns_error_when_missing_token(): void
    {
        $request = new WP_REST_Request();
        $result = Auth::user_id_from_request($request);

        $this->assertInstanceOf(WP_Error::class, $result);
        $this->assertSame('jwt_missing', $result->get_error_code());
    }

    public function test_user_id_from_request_returns_id_with_valid_token(): void
    {
        $tokenData = Jwt::issue(42);
        $request = new WP_REST_Request();
        $request->set_header('authorization', 'Bearer ' . $tokenData['token']);

        $result = Auth::user_id_from_request($request);

        $this->assertSame(42, $result);
        $this->assertSame(42, $GLOBALS['current_user_id']);
    }
}
