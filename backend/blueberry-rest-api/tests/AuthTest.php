<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Rest\Auth;
use Blueberry\Rest\AuthController;
use Blueberry\Support\Jwt;
use PHPUnit\Framework\TestCase;
use WP_Error;
use WP_REST_Request;

final class AuthTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        $GLOBALS['transients'] = [];
        $GLOBALS['deleted_users'] = [];
        $_SERVER['REMOTE_ADDR'] = '203.0.113.9';
    }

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

    public function test_token_of_a_deleted_user_is_rejected(): void
    {
        $request = $this->requestWithToken(Jwt::issue(42)['token']);
        $GLOBALS['deleted_users'] = [42];

        $this->assertSame('jwt_invalid', Auth::require_jwt($request)->get_error_code());
        $this->assertSame('jwt_invalid', Auth::user_id_from_request($request)->get_error_code());
    }

    public function test_token_without_user_id_is_rejected_by_the_permission_check(): void
    {
        $request = $this->requestWithToken($this->signedToken(['exp' => time() + 60, 'data' => []]));

        $this->assertSame('jwt_invalid', Auth::require_jwt($request)->get_error_code());
    }

    public function test_token_without_expiry_is_rejected(): void
    {
        $token = $this->signedToken(['data' => ['user' => ['id' => 42]]]);

        $result = Jwt::verify($token);

        $this->assertInstanceOf(WP_Error::class, $result);
        $this->assertSame('jwt_expired', $result->get_error_code());
    }

    public function test_login_is_blocked_after_five_failures_even_with_the_right_password(): void
    {
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $failed = AuthController::login($this->loginRequest('alice', 'wrong'));
            $this->assertSame('invalid_credentials', $failed->get_error_code());
        }

        $blocked = AuthController::login($this->loginRequest('alice', 'right-password'));

        $this->assertInstanceOf(WP_Error::class, $blocked);
        $this->assertSame('too_many_requests', $blocked->get_error_code());
        $this->assertSame(429, $blocked->get_error_data()['status']);
    }

    public function test_successful_login_clears_the_failure_count(): void
    {
        AuthController::login($this->loginRequest('alice', 'wrong'));

        $result = AuthController::login($this->loginRequest('alice', 'right-password'));

        $this->assertIsArray($result);
        $this->assertSame(7, $result['user_id']);
        $this->assertSame([], $GLOBALS['transients']);
    }

    private function requestWithToken(string $token): WP_REST_Request
    {
        $request = new WP_REST_Request();
        $request->set_header('authorization', 'Bearer ' . $token);
        return $request;
    }

    private function loginRequest(string $username, string $password): WP_REST_Request
    {
        $request = new WP_REST_Request();
        $request->set_param('username', $username);
        $request->set_param('password', $password);
        return $request;
    }

    /** Signs a payload with the real secret through Jwt's private encoder. */
    private function signedToken(array $payload): string
    {
        $encode = new \ReflectionMethod(Jwt::class, 'encode');
        $secret = new \ReflectionMethod(Jwt::class, 'secret');
        return $encode->invoke(null, $payload, $secret->invoke(null));
    }
}
