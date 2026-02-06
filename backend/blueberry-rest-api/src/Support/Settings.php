<?php

declare(strict_types=1);

namespace Blueberry\Support;

final class Settings
{
    private const TABLE = 'blueberry_settings';
    private static ?bool $tableExists = null;

    /**
     * Fetch a setting value from the plugin table. Returns $default when the
     * table is not present yet (e.g., before activation).
     */
    public static function get(string $key, string $default = ''): string
    {
        if (!self::table_exists()) {
            return $default;
        }

        global $wpdb;
        $table = self::table_name();
        $value = $wpdb->get_var(
            $wpdb->prepare("SELECT setting_value FROM {$table} WHERE setting_key = %s", $key)
        );

        if ($value === null) {
            return $default;
        }

        return (string) $value;
    }

    public static function set(string $key, string $value): void
    {
        if (!self::table_exists()) {
            return;
        }

        global $wpdb;
        $table = self::table_name();
        $wpdb->replace(
            $table,
            [
                'setting_key' => $key,
                'setting_value' => $value,
                'updated_at' => current_time('mysql'),
            ],
            ['%s', '%s', '%s']
        );
    }

    public static function mail_settings(): array
    {
        $mailer = self::get('mail_mailer', '');
        if ($mailer === '') {
            $mailer = self::env('BLUEBERRY_MAIL_MAILER', 'smtp');
        }

        $host = self::get('mail_host', '');
        if ($host === '') {
            $host = self::env('BLUEBERRY_MAIL_HOST', '');
        }

        $port = self::get('mail_port', '');
        if ($port === '') {
            $port = self::env('BLUEBERRY_MAIL_PORT', '587');
        }

        $username = self::get('mail_username', '');
        if ($username === '') {
            $username = self::env('BLUEBERRY_MAIL_USERNAME', '');
        }

        $password = self::get('mail_password', '');
        if ($password === '') {
            $password = self::env('BLUEBERRY_MAIL_PASSWORD', '');
        }

        $encryption = self::get('mail_encryption', '');
        if ($encryption === '') {
            $encryption = self::env('BLUEBERRY_MAIL_ENCRYPTION', 'tls');
        }

        $fromAddress = self::get('mail_from_address', '');
        if ($fromAddress === '') {
            $fromAddress = self::env('BLUEBERRY_MAIL_FROM_ADDRESS', '');
        }

        $fromName = self::get('mail_from_name', '');
        if ($fromName === '') {
            $fromName = self::env('BLUEBERRY_MAIL_FROM_NAME', '');
        }

        return [
            'mailer' => $mailer,
            'host' => $host,
            'port' => $port,
            'username' => $username,
            'password' => $password,
            'encryption' => $encryption,
            'from_address' => $fromAddress,
            'from_name' => $fromName,
        ];
    }

    public static function jwt_secret(): string
    {
        return self::get('jwt_secret', '');
    }

    /**
     * Persist SMTP configuration. Password is only updated when provided.
     */
    public static function update_mail_settings(array $input): void
    {
        $values = [
            'mail_mailer' => sanitize_text_field((string) ($input['mailer'] ?? 'smtp')),
            'mail_host' => sanitize_text_field((string) ($input['host'] ?? '')),
            'mail_port' => sanitize_text_field((string) ($input['port'] ?? '')),
            'mail_username' => sanitize_text_field((string) ($input['username'] ?? '')),
            'mail_encryption' => sanitize_text_field((string) ($input['encryption'] ?? '')),
            'mail_from_address' => sanitize_email((string) ($input['from_address'] ?? '')),
            'mail_from_name' => sanitize_text_field((string) ($input['from_name'] ?? '')),
        ];

        foreach ($values as $key => $value) {
            self::set($key, $value);
        }

        if (array_key_exists('password', $input)) {
            $password = (string) $input['password'];
            if ($password !== '') {
                self::set('mail_password', $password);
            }
        }
    }

    public static function update_jwt_secret(string $secret): void
    {
        $secret = sanitize_text_field($secret);
        if ($secret === '') {
            return;
        }
        self::set('jwt_secret', $secret);
    }

    public static function table_name(): string
    {
        global $wpdb;
        return $wpdb->prefix . self::TABLE;
    }

    public static function table_exists(): bool
    {
        if (self::$tableExists !== null) {
            return self::$tableExists;
        }

        global $wpdb;
        $table = self::table_name();
        $pattern = $wpdb->esc_like($table);
        $sql = $wpdb->prepare('SHOW TABLES LIKE %s', $pattern);
        $found = $wpdb->get_var($sql);
        self::$tableExists = ($found === $table);
        return self::$tableExists;
    }

    private static function env(string $key, string $default = ''): string
    {
        $value = $_ENV[$key] ?? $_SERVER[$key] ?? getenv($key);
        if ($value === false || $value === null) {
            return $default;
        }
        $value = trim((string) $value);
        return $value !== '' ? $value : $default;
    }
}
