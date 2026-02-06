<?php

declare(strict_types=1);

namespace Blueberry\Tests;

use Blueberry\Support\Jwt;
use Blueberry\Support\Settings;
use PHPUnit\Framework\TestCase;

final class SettingsTest extends TestCase
{
    private FakeWpdb $wpdb;

    protected function setUp(): void
    {
        parent::setUp();
        $this->wpdb = new FakeWpdb();
        $GLOBALS['wpdb'] = $this->wpdb;
    }

    public function test_mail_settings_defaults(): void
    {
        $settings = Settings::mail_settings();
        $this->assertSame('smtp', $settings['mailer']);
        $this->assertSame('587', $settings['port']);
        $this->assertSame('tls', $settings['encryption']);
    }

    public function test_update_mail_settings_keeps_password_when_empty(): void
    {
        Settings::update_mail_settings([
            'mailer' => 'smtp',
            'host' => 'smtp.example.com',
            'port' => '2525',
            'username' => 'user',
            'password' => 'secret',
            'encryption' => 'tls',
            'from_address' => 'noreply@example.com',
            'from_name' => 'TakovoBerry',
        ]);

        Settings::update_mail_settings([
            'mailer' => 'smtp',
            'host' => 'smtp.other.com',
            'port' => '2526',
            'username' => 'user2',
            'password' => '',
            'encryption' => 'ssl',
            'from_address' => 'hello@example.com',
            'from_name' => 'TB',
        ]);

        $settings = Settings::mail_settings();
        $this->assertSame('smtp.other.com', $settings['host']);
        $this->assertSame('2526', $settings['port']);
        $this->assertSame('user2', $settings['username']);
        $this->assertSame('secret', $settings['password']);
        $this->assertSame('ssl', $settings['encryption']);
    }

    public function test_update_jwt_secret_is_used_by_jwt(): void
    {
        Settings::update_jwt_secret('unit-test-secret');
        $token = Jwt::issue(7);

        $this->assertArrayHasKey('token', $token);
        $payload = Jwt::verify($token['token']);
        $this->assertIsArray($payload);
        $this->assertSame(7, $payload['data']['user']['id']);
    }
}

final class FakeWpdb
{
    public string $prefix = 'wp_';
    private array $data = [];

    public function prepare(string $query, string $value): string
    {
        $safe = str_replace("'", "\\'", $value);
        return str_replace('%s', "'" . $safe . "'", $query);
    }

    public function esc_like(string $text): string
    {
        return $text;
    }

    public function get_var(string $query): ?string
    {
        if (str_contains($query, 'SHOW TABLES LIKE')) {
            $table = $this->prefix . 'blueberry_settings';
            return $table;
        }

        if (preg_match("/setting_key\\s*=\\s*'?([^']+)'?/i", $query, $matches)) {
            $key = $matches[1] ?? '';
            return $this->data[$key]['setting_value'] ?? null;
        }

        return null;
    }

    public function replace(string $table, array $data, array $format): void
    {
        $key = (string) ($data['setting_key'] ?? '');
        if ($key === '') {
            return;
        }
        $this->data[$key] = [
            'setting_value' => (string) ($data['setting_value'] ?? ''),
            'updated_at' => (string) ($data['updated_at'] ?? ''),
        ];
    }
}

if (!function_exists('current_time')) {
    function current_time(string $type = 'mysql'): string
    {
        return '2026-01-26 00:00:00';
    }
}
