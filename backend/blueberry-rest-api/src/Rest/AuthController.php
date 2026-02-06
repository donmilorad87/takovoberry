<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Support\Jwt;
use Blueberry\Support\Localization;
use WP_Error;
use WP_REST_Request;

final class AuthController
{
    /**
     * Login endpoint: validates credentials and returns a JWT + user profile.
     */
    public static function login(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $username = (string) $request->get_param('username');
        $password = (string) $request->get_param('password');

        if ($username === '' || $password === '') {
            return new WP_Error(
                'invalid_request',
                Localization::t($language, 'api.invalid_request'),
                ['status' => 400]
            );
        }

        $user = wp_authenticate($username, $password);
        if (is_wp_error($user)) {
            return new WP_Error(
                'invalid_credentials',
                Localization::t($language, 'api.invalid_credentials'),
                ['status' => 401]
            );
        }

        $token_data = Jwt::issue((int) $user->ID);

        return [
            'token' => $token_data['token'],
            'user_id' => (int) $user->ID,
            'username' => $user->user_login,
            'display_name' => $user->display_name,
            'roles' => $user->roles,
            'expires_in' => $token_data['expires_in'],
        ];
    }

    public static function me(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        // Returns the authenticated user based on the JWT payload.
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $user = get_user_by('id', $user_id);
        if (!$user) {
            return new WP_Error(
                'user_not_found',
                Localization::t($language, 'api.user_not_found'),
                ['status' => 404]
            );
        }

        return [
            'user_id' => (int) $user->ID,
            'username' => $user->user_login,
            'display_name' => $user->display_name,
            'roles' => $user->roles,
        ];
    }
}
