<?php

declare(strict_types=1);

require __DIR__ . '/../vendor/autoload.php';
require __DIR__ . '/Support/FakeOrm.php';

if (!defined('BLUEBERRY_PLUGIN_DIR')) {
    define('BLUEBERRY_PLUGIN_DIR', dirname(__DIR__));
}

if (!defined('BLUEBERRY_PLUGIN_FILE')) {
    define('BLUEBERRY_PLUGIN_FILE', dirname(__DIR__) . '/blueberry-rest-api.php');
}

if (!defined('ABSPATH')) {
    define('ABSPATH', dirname(__DIR__) . '/');
}

if (!defined('HOUR_IN_SECONDS')) {
    define('HOUR_IN_SECONDS', 3600);
}

if (!function_exists('home_url')) {
    function home_url(): string
    {
        return 'http://example.test';
    }
}

if (!function_exists('wp_salt')) {
    function wp_salt(string $key = ''): string
    {
        return 'test-secret';
    }
}

if (!function_exists('wp_json_encode')) {
    function wp_json_encode($data, int $options = 0): string|false
    {
        return json_encode($data, $options);
    }
}

if (!function_exists('sanitize_text_field')) {
    function sanitize_text_field(string $text): string
    {
        return trim($text);
    }
}

if (!function_exists('sanitize_textarea_field')) {
    function sanitize_textarea_field(string $text): string
    {
        return trim($text);
    }
}

if (!function_exists('sanitize_email')) {
    function sanitize_email(string $email): string
    {
        return trim($email);
    }
}

if (!function_exists('is_email')) {
    function is_email(string $email): bool
    {
        return filter_var($email, FILTER_VALIDATE_EMAIL) !== false;
    }
}

if (!function_exists('esc_url_raw')) {
    function esc_url_raw(string $url): string
    {
        return trim($url);
    }
}

if (!function_exists('wp_set_current_user')) {
    function wp_set_current_user(int $user_id): void
    {
        $GLOBALS['current_user_id'] = $user_id;
    }
}

if (!function_exists('current_time')) {
    function current_time(string $type = 'mysql'): string
    {
        return '2026-01-26 00:00:00';
    }
}

// Transients live in $GLOBALS['transients'] (expiry ignored); tests reset it in setUp.
if (!function_exists('get_transient')) {
    function get_transient(string $name): mixed
    {
        return $GLOBALS['transients'][$name] ?? false;
    }
}

if (!function_exists('set_transient')) {
    function set_transient(string $name, mixed $value, int $expiration = 0): bool
    {
        $GLOBALS['transients'][$name] = $value;
        return true;
    }
}

if (!function_exists('delete_transient')) {
    function delete_transient(string $name): bool
    {
        unset($GLOBALS['transients'][$name]);
        return true;
    }
}

// Every user id exists unless listed in $GLOBALS['deleted_users'].
if (!function_exists('get_userdata')) {
    function get_userdata(int $user_id): object|false
    {
        return in_array($user_id, $GLOBALS['deleted_users'] ?? [], true) ? false : (object) ['ID' => $user_id];
    }
}

// The one valid login is alice / right-password.
if (!function_exists('wp_authenticate')) {
    function wp_authenticate(string $username, string $password): object
    {
        if ($username === 'alice' && $password === 'right-password') {
            return (object) ['ID' => 7, 'user_login' => 'alice', 'display_name' => 'Alice', 'roles' => ['subscriber']];
        }
        return new WP_Error('incorrect_password', 'Wrong password');
    }
}

if (!function_exists('wp_get_environment_type')) {
    function wp_get_environment_type(): string
    {
        return $GLOBALS['wp_environment_type'] ?? 'production';
    }
}

// Like WordPress: rejects loopback and private hosts.
if (!function_exists('wp_http_validate_url')) {
    function wp_http_validate_url(string $url): string|false
    {
        $host = (string) parse_url($url, PHP_URL_HOST);
        return in_array($host, ['localhost', '127.0.0.1', '10.0.0.5'], true) ? false : $url;
    }
}

if (!function_exists('wp_get_upload_dir')) {
    function wp_get_upload_dir(): array
    {
        return $GLOBALS['upload_dir'] ?? ['baseurl' => '', 'basedir' => ''];
    }
}

if (!isset($GLOBALS['wpdb'])) {
    class WpdbStub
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

    $GLOBALS['wpdb'] = new WpdbStub();
}

if (!class_exists('WP_Error')) {
    class WP_Error
    {
        private string $code;
        private string $message;
        private array $data;

        public function __construct(string $code = '', string $message = '', array $data = [])
        {
            $this->code = $code;
            $this->message = $message;
            $this->data = $data;
        }

        public function get_error_code(): string
        {
            return $this->code;
        }

        public function get_error_message(): string
        {
            return $this->message;
        }

        public function get_error_data(): array
        {
            return $this->data;
        }
    }
}

if (!function_exists('is_wp_error')) {
    function is_wp_error($thing): bool
    {
        return $thing instanceof WP_Error;
    }
}

if (!class_exists('WP_REST_Request')) {
    class WP_REST_Request implements ArrayAccess
    {
        private array $headers = [];
        private array $params = [];
        private array $json = [];
        private array $files = [];

        public function set_header(string $name, string $value): void
        {
            $this->headers[strtolower($name)] = $value;
        }

        public function get_header(string $name): ?string
        {
            $key = strtolower($name);
            return $this->headers[$key] ?? null;
        }

        public function set_param(string $name, $value): void
        {
            $this->params[$name] = $value;
        }

        public function get_param(string $name): mixed
        {
            return $this->params[$name] ?? null;
        }

        public function get_params(): array
        {
            return $this->params;
        }

        public function set_json_params(array $params): void
        {
            $this->json = $params;
        }

        public function get_json_params(): array
        {
            return $this->json;
        }

        public function set_file_params(array $files): void
        {
            $this->files = $files;
        }

        public function get_file_params(): array
        {
            return $this->files;
        }

        public function offsetExists(mixed $offset): bool
        {
            return array_key_exists($offset, $this->params);
        }

        public function offsetGet(mixed $offset): mixed
        {
            return $this->params[$offset] ?? null;
        }

        public function offsetSet(mixed $offset, mixed $value): void
        {
            if ($offset === null) {
                return;
            }
            $this->params[$offset] = $value;
        }

        public function offsetUnset(mixed $offset): void
        {
            unset($this->params[$offset]);
        }
    }
}
