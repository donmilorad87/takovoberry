<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Plantation;
use Blueberry\Support\EmailTemplate;
use Blueberry\Support\Localization;
use Blueberry\Support\PdfReportBuilder;
use WP_Error;
use WP_REST_Request;

final class EmailController
{
    /**
     * Build a visits PDF and email it to the provided recipient.
     */
    public static function send_visits(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        // Pull payload from JSON or form params and validate recipient.
        $data = self::data_from_request($request);
        $to = self::normalize_email($data['to'] ?? '');
        if ($to === '') {
            return new WP_Error(
                'invalid_email',
                Localization::t($language, 'api.invalid_email'),
                ['status' => 400]
            );
        }

        // Authentication guard.
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        // Resolve plantation metadata for the PDF header.
        $meta = self::resolve_meta($data, $user_id, $language);
        if (is_wp_error($meta)) {
            return $meta;
        }

        $raw = $data['visits'] ?? [];
        if (!is_array($raw) || empty($raw)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_visits'),
                ['status' => 400]
            );
        }

        $visits = self::map_items($raw, function (array $visit): array {
            return [
                'id' => $visit['id'] ?? null,
                'date' => sanitize_text_field((string) ($visit['date'] ?? '')),
                'phenophase' => sanitize_text_field((string) ($visit['phenophase'] ?? '')),
                'note' => sanitize_textarea_field((string) ($visit['note'] ?? '')),
                'image' => esc_url_raw((string) ($visit['image'] ?? '')),
                'todo' => PdfReportBuilder::normalizeTodos($visit['todo'] ?? $visit['todos'] ?? []),
            ];
        });
        if (empty($visits)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_visits'),
                ['status' => 400]
            );
        }

        error_log('[Blueberry Email] visits:build start count=' . count($visits));
        try {
            $pdf = PdfReportBuilder::visits($visits, $meta);
        } catch (\Throwable $error) {
            error_log('[Blueberry Email] visits:build exception ' . $error->getMessage());
            error_log($error->getTraceAsString());
            return new WP_Error('pdf_generation_failed', $error->getMessage(), ['status' => 500]);
        }
        if (is_wp_error($pdf)) {
            error_log('[Blueberry Email] visits:build error ' . $pdf->get_error_message());
            return Localization::translate_error($pdf, $language);
        }
        $size = file_exists($pdf) ? filesize($pdf) : false;
        error_log('[Blueberry Email] visits:build ok path=' . $pdf . ' size=' . ($size === false ? 'n/a' : $size));

        [$subject, $name, $body] = self::email_fields($data, $language);
        $sent = self::send_mail($to, $subject, $pdf, $name, $body, $language);
        @unlink($pdf);

        if (is_wp_error($sent)) {
            return Localization::translate_error($sent, $language);
        }
        if (!$sent) {
            return new WP_Error(
                'email_failed',
                Localization::t($language, 'api.email_failed'),
                ['status' => 500]
            );
        }

        return ['sent' => true];
    }

    public static function send_infrastructure(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $data = self::data_from_request($request);
        $to = self::normalize_email($data['to'] ?? '');
        if ($to === '') {
            return new WP_Error(
                'invalid_email',
                Localization::t($language, 'api.invalid_email'),
                ['status' => 400]
            );
        }

        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $meta = self::resolve_meta($data, $user_id, $language);
        if (is_wp_error($meta)) {
            return $meta;
        }

        $raw = $data['items'] ?? [];
        if (!is_array($raw) || empty($raw)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_items'),
                ['status' => 400]
            );
        }

        $items = self::map_items($raw, function (array $item): array {
            return [
                'name' => sanitize_text_field((string) ($item['name'] ?? '')),
                'quantity' => sanitize_text_field((string) ($item['quantity'] ?? '')),
                'image' => esc_url_raw((string) ($item['image'] ?? '')),
            ];
        });
        if (empty($items)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_items'),
                ['status' => 400]
            );
        }

        error_log('[Blueberry Email] infrastructure:build start count=' . count($items));
        try {
            $pdf = PdfReportBuilder::infrastructure($items, $meta);
        } catch (\Throwable $error) {
            error_log('[Blueberry Email] infrastructure:build exception ' . $error->getMessage());
            error_log($error->getTraceAsString());
            return new WP_Error('pdf_generation_failed', $error->getMessage(), ['status' => 500]);
        }
        if (is_wp_error($pdf)) {
            error_log('[Blueberry Email] infrastructure:build error ' . $pdf->get_error_message());
            return Localization::translate_error($pdf, $language);
        }
        $size = file_exists($pdf) ? filesize($pdf) : false;
        error_log('[Blueberry Email] infrastructure:build ok path=' . $pdf . ' size=' . ($size === false ? 'n/a' : $size));

        [$subject, $name, $body] = self::email_fields($data, $language);
        $sent = self::send_mail($to, $subject, $pdf, $name, $body, $language);
        @unlink($pdf);

        if (is_wp_error($sent)) {
            return Localization::translate_error($sent, $language);
        }
        if (!$sent) {
            return new WP_Error(
                'email_failed',
                Localization::t($language, 'api.email_failed'),
                ['status' => 500]
            );
        }

        return ['sent' => true];
    }

    public static function send_analyses(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $data = self::data_from_request($request);
        $to = self::normalize_email($data['to'] ?? '');
        if ($to === '') {
            return new WP_Error(
                'invalid_email',
                Localization::t($language, 'api.invalid_email'),
                ['status' => 400]
            );
        }

        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $meta = self::resolve_meta($data, $user_id, $language);
        if (is_wp_error($meta)) {
            return $meta;
        }

        $raw = $data['analyses'] ?? [];
        if (!is_array($raw) || empty($raw)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_analyses'),
                ['status' => 400]
            );
        }

        $analyses = self::map_items($raw, function (array $item): array {
            return [
                'type' => sanitize_text_field((string) ($item['type'] ?? '')),
                'date' => sanitize_text_field((string) ($item['date'] ?? '')),
                'url' => esc_url_raw((string) ($item['url'] ?? '')),
            ];
        });
        if (empty($analyses)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_analyses'),
                ['status' => 400]
            );
        }

        error_log('[Blueberry Email] analyses:build start count=' . count($analyses));
        try {
            $pdf = PdfReportBuilder::analyses($analyses, $meta);
        } catch (\Throwable $error) {
            error_log('[Blueberry Email] analyses:build exception ' . $error->getMessage());
            error_log($error->getTraceAsString());
            return new WP_Error('pdf_generation_failed', $error->getMessage(), ['status' => 500]);
        }
        if (is_wp_error($pdf)) {
            error_log('[Blueberry Email] analyses:build error ' . $pdf->get_error_message());
            return Localization::translate_error($pdf, $language);
        }
        $size = file_exists($pdf) ? filesize($pdf) : false;
        error_log('[Blueberry Email] analyses:build ok path=' . $pdf . ' size=' . ($size === false ? 'n/a' : $size));

        [$subject, $name, $body] = self::email_fields($data, $language);
        $sent = self::send_mail($to, $subject, $pdf, $name, $body, $language);
        @unlink($pdf);

        if (is_wp_error($sent)) {
            return Localization::translate_error($sent, $language);
        }
        if (!$sent) {
            return new WP_Error(
                'email_failed',
                Localization::t($language, 'api.email_failed'),
                ['status' => 500]
            );
        }

        return ['sent' => true];
    }

    public static function send_timeline(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $data = self::data_from_request($request);
        $to = self::normalize_email($data['to'] ?? '');
        if ($to === '') {
            return new WP_Error(
                'invalid_email',
                Localization::t($language, 'api.invalid_email'),
                ['status' => 400]
            );
        }

        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $meta = self::resolve_meta($data, $user_id, $language);
        if (is_wp_error($meta)) {
            return $meta;
        }

        $raw = $data['events'] ?? [];
        if (!is_array($raw) || empty($raw)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_events'),
                ['status' => 400]
            );
        }

        $events = self::map_items($raw, function (array $event): array {
            $type = sanitize_text_field((string) ($event['type'] ?? ''));
            $payload = is_array($event['payload'] ?? null) ? $event['payload'] : [];
            return [
                'type' => $type,
                'date' => sanitize_text_field((string) ($event['date'] ?? '')),
                'payload' => [
                    'phenophase' => sanitize_text_field((string) ($payload['phenophase'] ?? '')),
                    'note' => sanitize_textarea_field((string) ($payload['note'] ?? '')),
                    'image' => esc_url_raw((string) ($payload['image'] ?? '')),
                    'todo' => PdfReportBuilder::normalizeTodos($payload['todo'] ?? $payload['todos'] ?? []),
                    'url' => esc_url_raw((string) ($payload['url'] ?? '')),
                ],
                'id' => $event['id'] ?? null,
            ];
        });
        if (empty($events)) {
            return new WP_Error(
                'invalid_payload',
                Localization::t($language, 'api.invalid_payload_events'),
                ['status' => 400]
            );
        }

        error_log('[Blueberry Email] timeline:build start count=' . count($events));
        try {
            $pdf = PdfReportBuilder::timeline($events, $meta);
        } catch (\Throwable $error) {
            error_log('[Blueberry Email] timeline:build exception ' . $error->getMessage());
            error_log($error->getTraceAsString());
            return new WP_Error('pdf_generation_failed', $error->getMessage(), ['status' => 500]);
        }
        if (is_wp_error($pdf)) {
            error_log('[Blueberry Email] timeline:build error ' . $pdf->get_error_message());
            return Localization::translate_error($pdf, $language);
        }
        $size = file_exists($pdf) ? filesize($pdf) : false;
        error_log('[Blueberry Email] timeline:build ok path=' . $pdf . ' size=' . ($size === false ? 'n/a' : $size));

        [$subject, $name, $body] = self::email_fields($data, $language);
        $sent = self::send_mail($to, $subject, $pdf, $name, $body, $language);
        @unlink($pdf);

        if (is_wp_error($sent)) {
            return Localization::translate_error($sent, $language);
        }
        if (!$sent) {
            return new WP_Error(
                'email_failed',
                Localization::t($language, 'api.email_failed'),
                ['status' => 500]
            );
        }

        return ['sent' => true];
    }

    private static function data_from_request(WP_REST_Request $request): array
    {
        // Some clients send JSON; others send form-encoded params.
        $data = $request->get_json_params();
        if (!is_array($data) || empty($data)) {
            $data = $request->get_params();
        }
        return is_array($data) ? $data : [];
    }

    private static function normalize_email(string $value): string
    {
        // Use WordPress helpers for normalization and validation.
        $email = sanitize_email($value);
        return is_email($email) ? $email : '';
    }

    private static function resolve_meta(array $data, int $user_id, string $language): array|WP_Error
    {
        // Resolve plantation metadata for the PDF header (name + id).
        $plantation_id = (int) ($data['plantation_id'] ?? 0);
        $plantation_name = sanitize_text_field((string) ($data['plantation_name'] ?? ''));

        if ($plantation_id > 0) {
            $plantation = Plantation::query()
                ->where('id', $plantation_id)
                ->where('wp_user', $user_id)
                ->first();
            if (!$plantation) {
                return new WP_Error(
                    'plantation_not_found',
                    Localization::t($language, 'api.plantation_not_found'),
                    ['status' => 404]
                );
            }
            if ($plantation_name === '') {
                $plantation_name = (string) ($plantation->name ?? '');
            }
        }

        return [
            'plantation_name' => $plantation_name,
            'plantation_id' => $plantation_id,
            'generated_at' => current_time('Y-m-d H:i'),
            'language' => $language,
        ];
    }

    private static function send_mail(
        string $to,
        string $subject,
        string $pdfPath,
        string $recipientName,
        string $bodyText,
        string $language
    ): bool|WP_Error
    {
        if (!is_string($pdfPath) || $pdfPath === '' || !file_exists($pdfPath) || !is_readable($pdfPath)) {
            return new WP_Error(
                'pdf_missing',
                Localization::t($language, 'api.pdf_missing'),
                ['status' => 500]
            );
        }
        $size = filesize($pdfPath);
        if ($size === false || $size === 0) {
            return new WP_Error(
                'pdf_empty',
                Localization::t($language, 'api.pdf_empty'),
                ['status' => 500]
            );
        }

        $message = EmailTemplate::render($recipientName, $bodyText, $subject, $language);
        $headers = ['Content-Type: text/html; charset=UTF-8'];
        error_log('[Blueberry Email] send start to=' . $to . ' subject=' . $subject . ' size=' . $size);
        $sent = wp_mail($to, $subject, $message, $headers, [$pdfPath]);
        if (!$sent) {
            error_log('[Blueberry Email] send failed to=' . $to . ' subject=' . $subject);
        }
        return $sent;
    }

    /**
     * Map a raw payload list to a normalized array, skipping invalid entries.
     */
    private static function map_items(array $raw, callable $mapper): array
    {
        $items = [];
        foreach ($raw as $entry) {
            if (!is_array($entry)) {
                continue;
            }
            $items[] = $mapper($entry);
        }
        return $items;
    }

    /**
     * Extract optional email fields with sane defaults.
     *
     * @return array{0:string,1:string,2:string}
     */
    private static function email_fields(array $data, string $language): array
    {
        $subject = sanitize_text_field((string) ($data['subject'] ?? ''));
        if ($subject === '') {
            $subject = Localization::t($language, 'email.default_subject');
        }

        $name = sanitize_text_field((string) ($data['name'] ?? ''));
        $body = sanitize_textarea_field((string) ($data['body'] ?? ''));

        return [$subject, $name, $body];
    }
}
