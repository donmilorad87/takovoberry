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
        $user_id = self::user_id_from_request($request);

        return is_wp_error($user_id) ? $user_id : true;
    }

    /**
     * The id of the user the request's JWT belongs to (who must still exist); also sets the current user.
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

        $user_id = (int) ($payload['data']['user']['id'] ?? 0);
        if ($user_id <= 0 || get_userdata($user_id) === false) {
            return new WP_Error(
                'jwt_invalid',
                Localization::t($language, 'api.jwt_missing_user'),
                ['status' => 401]
            );
        }

        wp_set_current_user($user_id);

        return $user_id;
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
