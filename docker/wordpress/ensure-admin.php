<?php
/**
 * Creates the default administrator from WP_ADMIN_USER / WP_ADMIN_PASSWORD / WP_ADMIN_EMAIL when it is missing.
 * Run by docker-entrypoint.sh. An existing user is never changed (no password or role reset).
 * Prints DEFAULT_ADMIN_DONE last once there is nothing left to try; without it the entrypoint retries (MySQL still booting).
 */

$login    = (string) getenv('WP_ADMIN_USER');
$password = (string) getenv('WP_ADMIN_PASSWORD');
$email    = (string) getenv('WP_ADMIN_EMAIL');

if ($login === '' || $password === '' || $email === '') {
    fwrite(STDERR, "[default-admin] skipped: WP_ADMIN_USER, WP_ADMIN_PASSWORD and WP_ADMIN_EMAIL must all be set\n");
    exit("DEFAULT_ADMIN_DONE\n");
}

// No redirect to the installer and no plugins loaded; WordPress dies here (without the marker) while MySQL is down.
define('WP_INSTALLING', true);
require '/var/www/html/wp-load.php';

if (!is_blog_installed()) {
    fwrite(STDERR, "[default-admin] skipped: WordPress is not installed yet; '$login' is created on the next container start\n");
} elseif (username_exists($login)) {
    fwrite(STDERR, "[default-admin] '$login' already exists, left unchanged\n");
} else {
    $result = wp_insert_user([
        'user_login' => $login,
        'user_pass'  => $password,
        'user_email' => $email,
        'role'       => 'administrator',
    ]);
    fwrite(STDERR, is_wp_error($result)
        ? "[default-admin] could not create '$login': " . $result->get_error_message() . "\n"
        : "[default-admin] created administrator '$login'\n");
}

echo "DEFAULT_ADMIN_DONE\n";
