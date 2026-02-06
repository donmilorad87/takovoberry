<?php

declare(strict_types=1);

namespace Blueberry\Database;

final class Schema
{
    /**
     * Create or update all plugin tables on activation.
     */
    public static function create_tables(): void
    {
        global $wpdb;

        require_once ABSPATH . 'wp-admin/includes/upgrade.php';

        $charset_collate = $wpdb->get_charset_collate();
        $prefix = $wpdb->prefix . 'blueberry_';

        $tables = [];

        $tables[] = "CREATE TABLE {$prefix}plantations (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            name TEXT NOT NULL,
            geo_location TEXT NULL,
            area TEXT NULL,
            type TEXT NULL,
            owner TEXT NULL,
            image TEXT NULL,
            todo_list LONGTEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}todos (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            name TEXT NOT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}visits (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            date TEXT NULL,
            phenophase TEXT NULL,
            image TEXT NULL,
            todo LONGTEXT NULL,
            note TEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}infrastructure (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            name TEXT NOT NULL,
            quantity DECIMAL(12,2) NULL,
            image TEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}transactions (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            date TEXT NULL,
            value DECIMAL(12,2) NULL,
            description TEXT NULL,
            paid TINYINT(1) DEFAULT 0,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}water_analyses (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            url TEXT NULL,
            date TEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}soil_analyses (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            url TEXT NULL,
            date TEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}sap_analyses (
            id BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
            plantation_id BIGINT(20) UNSIGNED NOT NULL,
            url TEXT NULL,
            date TEXT NULL,
            wp_user BIGINT(20) UNSIGNED NOT NULL,
            created_at DATETIME NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (id),
            KEY plantation_id (plantation_id),
            KEY wp_user (wp_user)
        ) {$charset_collate};";

        $tables[] = "CREATE TABLE {$prefix}settings (
            setting_key VARCHAR(191) NOT NULL,
            setting_value LONGTEXT NULL,
            updated_at DATETIME NULL,
            PRIMARY KEY  (setting_key)
        ) {$charset_collate};";

        // dbDelta handles create/alter operations idempotently.
        foreach ($tables as $sql) {
            dbDelta($sql);
        }
    }
}
