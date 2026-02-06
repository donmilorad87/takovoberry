<?php

declare(strict_types=1);

namespace Blueberry\Support;

use WP_Error;
use WP_REST_Request;

final class Localization
{
    private const COOKIE_KEY = 'blueberry_language';
    private const DEFAULT_LANGUAGE = 'en';
    private const SUPPORTED = ['en', 'sr'];

    private static ?array $translations = null;

    public static function from_request(?WP_REST_Request $request = null): string
    {
        $header = '';
        if ($request) {
            $header = (string) $request->get_header('language');
            if ($header === '') {
                $header = (string) $request->get_header('accept-language');
            }
        }

        if ($header === '' && isset($_SERVER['HTTP_LANGUAGE'])) {
            $header = (string) $_SERVER['HTTP_LANGUAGE'];
        }
        if ($header === '' && isset($_SERVER['HTTP_ACCEPT_LANGUAGE'])) {
            $header = (string) $_SERVER['HTTP_ACCEPT_LANGUAGE'];
        }

        if ($header !== '') {
            $parts = preg_split('/[,;]/', $header);
            $raw = is_array($parts) && isset($parts[0]) ? (string) $parts[0] : $header;
            return self::normalize_language($raw);
        }

        return self::DEFAULT_LANGUAGE;
    }

    public static function from_cookie(): string
    {
        $cookie = isset($_COOKIE[self::COOKIE_KEY]) ? (string) $_COOKIE[self::COOKIE_KEY] : '';
        return self::normalize_language($cookie);
    }

    public static function normalize_language(?string $raw): string
    {
        $value = strtolower(trim((string) $raw));
        if ($value === '') {
            return self::DEFAULT_LANGUAGE;
        }

        if (strpos($value, 'sr') === 0 || strpos($value, 'rs') === 0) {
            return 'sr';
        }
        if (strpos($value, 'en') === 0) {
            return 'en';
        }

        return self::DEFAULT_LANGUAGE;
    }

    public static function t(string $language, string $key, array $params = []): string
    {
        $translations = self::translations();
        $language = self::normalize_language($language);
        $value = $translations[$language][$key] ?? $translations[self::DEFAULT_LANGUAGE][$key] ?? $key;
        foreach ($params as $param => $paramValue) {
            $value = str_replace('{' . $param . '}', (string) $paramValue, $value);
        }
        return $value;
    }

    public static function translate_error(WP_Error $error, string $language): WP_Error
    {
        $code = $error->get_error_code();
        $data = $error->get_error_data();
        $message = self::t($language, 'api.' . $code);
        if ($message === 'api.' . $code) {
            $message = $error->get_error_message();
        }

        return new WP_Error($code, $message, $data);
    }

    private static function translations(): array
    {
        if (self::$translations !== null) {
            return self::$translations;
        }

        $path = BLUEBERRY_PLUGIN_DIR . '/assets/i18n.json';
        if (!file_exists($path)) {
            self::$translations = [self::DEFAULT_LANGUAGE => []];
            return self::$translations;
        }

        $contents = file_get_contents($path);
        if ($contents === false) {
            self::$translations = [self::DEFAULT_LANGUAGE => []];
            return self::$translations;
        }

        $decoded = json_decode($contents, true);
        if (!is_array($decoded)) {
            self::$translations = [self::DEFAULT_LANGUAGE => []];
            return self::$translations;
        }

        self::$translations = $decoded;
        return self::$translations;
    }
}
