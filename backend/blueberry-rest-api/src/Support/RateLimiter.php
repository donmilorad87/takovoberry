<?php

declare(strict_types=1);

namespace Blueberry\Support;

/**
 * Counts attempts per key in a transient.
 * shortcut: the window restarts on every hit and the read-then-write can lose a hit under parallel requests;
 * good enough against brute force and spam, use an atomic store (object cache incr) if exact limits matter.
 */
final class RateLimiter
{
    public static function exceeded(string $key, int $max): bool
    {
        return (int) get_transient(self::name($key)) >= $max;
    }

    public static function hit(string $key, int $window_seconds): void
    {
        $name = self::name($key);
        set_transient($name, (int) get_transient($name) + 1, $window_seconds);
    }

    public static function clear(string $key): void
    {
        delete_transient(self::name($key));
    }

    private static function name(string $key): string
    {
        return 'blueberry_rl_' . md5($key);
    }
}
