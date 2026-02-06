<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Support\Jwt;
use Blueberry\Support\Localization;
use WP_Error;
use WP_REST_Request;

final class Auth
{
    /**
     * Permission callback for REST routes. Validates JWT and sets current user.
     */
    public static function require_jwt(WP_REST_Request $request): bool|WP_Error
    {
        $language = Localization::from_request($request);
        $token = self::extract_token($request);
        if ($token === null) {
            return new WP_Error('jwt_missing', Localization::t($language, 'api.jwt_missing'), ['status' => 401]);
        }

        $payload = Jwt::verify($token);
        if (is_wp_error($payload)) {
            return Localization::translate_error($payload, $language);
        }

        $user_id = $payload['data']['user']['id'] ?? null;
        if ($user_id) {
            wp_set_current_user((int) $user_id);
        }

        return true;
    }

    /**
     * Convenience helper for controllers that need the current user id.
     */
    public static function user_id_from_request(WP_REST_Request $request): int|WP_Error
    {
        $language = Localization::from_request($request);
        $token = self::extract_token($request);
        if ($token === null) {
            return new WP_Error('jwt_missing', Localization::t($language, 'api.jwt_missing'), ['status' => 401]);
        }

        $payload = Jwt::verify($token);
        if (is_wp_error($payload)) {
            return Localization::translate_error($payload, $language);
        }

        $user_id = $payload['data']['user']['id'] ?? null;
        if (!$user_id) {
            return new WP_Error(
                'jwt_invalid',
                Localization::t($language, 'api.jwt_missing_user'),
                ['status' => 401]
            );
        }

        wp_set_current_user((int) $user_id);

        return (int) $user_id;
    }

    private static function extract_token(WP_REST_Request $request): ?string
    {
        $header = $request->get_header('authorization');
        if (!$header) {
            return null;
        }

        if (preg_match('/Bearer\s+(.*)$/i', $header, $matches) !== 1) {
            return null;
        }

        return trim($matches[1]);
    }
}
