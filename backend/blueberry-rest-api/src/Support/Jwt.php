<?php

declare(strict_types=1);

namespace Blueberry\Support;

use WP_Error;

final class Jwt
{
    public const DEFAULT_TTL = 86400; // 24h

    /**
     * Issue a signed JWT for the given user id.
     */
    public static function issue(int $user_id, ?int $ttl = null): array
    {
        $secret = self::secret();
        $now = time();
        $expires = $now + ($ttl ?? self::DEFAULT_TTL);

        $payload = [
            'iss' => home_url(),
            'iat' => $now,
            'exp' => $expires,
            'data' => [
                'user' => [
                    'id' => $user_id,
                ],
            ],
        ];

        $token = self::encode($payload, $secret);

        return [
            'token' => $token,
            'expires_in' => $expires - $now,
        ];
    }

    /**
     * Validate and decode a JWT. Returns WP_Error on failure.
     */
    public static function verify(string $token): array|WP_Error
    {
        $secret = self::secret();
        $payload = self::decode($token, $secret);
        if (is_wp_error($payload)) {
            return $payload;
        }

        $now = time();
        // A token without an expiry would never expire: treat it as expired.
        if (!is_int($payload['exp'] ?? null) || $payload['exp'] < $now) {
            return new WP_Error('jwt_expired', 'Token has expired', ['status' => 401]);
        }

        return $payload;
    }

    private static function encode(array $payload, string $secret): string
    {
        $header = ['typ' => 'JWT', 'alg' => 'HS256'];
        $segments = [];
        $segments[] = self::base64url_encode(json_encode($header));
        $segments[] = self::base64url_encode(json_encode($payload));
        $signing_input = implode('.', $segments);
        $signature = hash_hmac('sha256', $signing_input, $secret, true);
        $segments[] = self::base64url_encode($signature);

        return implode('.', $segments);
    }

    private static function decode(string $token, string $secret): array|WP_Error
    {
        // Tokens are "header.payload.signature" base64url segments.
        $parts = explode('.', $token);
        if (count($parts) !== 3) {
            return new WP_Error('jwt_malformed', 'Token has an invalid format', ['status' => 401]);
        }

        [$header_b64, $payload_b64, $signature_b64] = $parts;

        $header = json_decode(self::base64url_decode($header_b64), true);
        $payload = json_decode(self::base64url_decode($payload_b64), true);

        if (!$header || !$payload) {
            return new WP_Error('jwt_invalid', 'Token could not be decoded', ['status' => 401]);
        }

        if (($header['alg'] ?? null) !== 'HS256') {
            return new WP_Error('jwt_invalid_alg', 'Token algorithm not supported', ['status' => 401]);
        }

        $signing_input = $header_b64 . '.' . $payload_b64;
        $expected = self::base64url_encode(hash_hmac('sha256', $signing_input, $secret, true));

        if (!hash_equals($expected, $signature_b64)) {
            return new WP_Error('jwt_invalid_signature', 'Token signature is invalid', ['status' => 401]);
        }

        return $payload;
    }

    private static function base64url_encode(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }

    private static function base64url_decode(string $data): string
    {
        $padding = strlen($data) % 4;
        if ($padding > 0) {
            $data .= str_repeat('=', 4 - $padding);
        }

        return base64_decode(strtr($data, '-_', '+/')) ?: '';
    }

    private static function secret(): string
    {
        // Prefer plugin-configured secret; fall back to WordPress salts.
        $secret = Settings::jwt_secret();
        if ($secret === '') {
            $secret = wp_salt('blueberry_jwt');
        }

        return $secret;
    }
}
