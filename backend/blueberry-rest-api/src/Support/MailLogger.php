<?php

declare(strict_types=1);

namespace Blueberry\Support;

use WP_Error;

final class MailLogger
{
    public static function logFailure(WP_Error $error): void
    {
        $data = $error->get_error_data();
        $summary = self::summarize($data);
        error_log('[Blueberry Mail] failed: ' . $error->get_error_message() . ' ' . $summary);
    }

    private static function summarize(mixed $data): string
    {
        if (!is_array($data)) {
            return '';
        }

        $to = $data['to'] ?? null;
        $subject = $data['subject'] ?? null;
        $attachments = $data['attachments'] ?? [];

        $attachmentSummary = self::summarizeAttachments($attachments);
        $payload = [
            'to' => is_array($to) ? implode(', ', $to) : (string) $to,
            'subject' => (string) $subject,
            'attachments' => $attachmentSummary,
        ];

        $encoded = function_exists('wp_json_encode') ? wp_json_encode($payload) : json_encode($payload);
        return is_string($encoded) ? $encoded : '';
    }

    private static function summarizeAttachments(mixed $attachments): array
    {
        if (!is_array($attachments)) {
            return [];
        }

        $result = [];
        foreach ($attachments as $path) {
            if (!is_string($path) || $path === '') {
                continue;
            }
            $size = file_exists($path) ? filesize($path) : false;
            $result[] = [
                'name' => basename($path),
                'size' => $size === false ? null : $size,
            ];
        }

        return $result;
    }
}
