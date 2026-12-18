<?php

declare(strict_types=1);

namespace Blueberry\Support;

use Mpdf\Mpdf;
use Mpdf\Output\Destination;
use Mpdf\HTMLParserMode;
use WP_Error;
use Blueberry\Support\Localization;

final class PdfReportBuilder
{
    private const LOGO_PATH = '/assets/takovoberry-logo.svg';
    private const DEFAULT_FONT = 'dejavusans';
    private const ALLOWED_REMOTE_SCHEMES = ['http', 'https'];
    private const HTML_CHUNK_SIZE = 200000;
    private const TODO_THUMB_MAX = 160;
    private const INVENTORY_IMAGE_MAX = 160;
    private const VISIT_IMAGE_MAX = 1200;

    private static ?string $logoDataUri = null;
    private static array $imageCache = [];
    private static array $tempImagePaths = [];

    /**
     * Render a PDF report for visit entries.
     */
    public static function visits(array $visits, array $meta = []): string|WP_Error
    {
        self::$imageCache = [];
        self::$tempImagePaths = [];
        $counts = self::countVisitImages($visits);
        self::logDebug('visits:summary', [
            'visit_count' => count($visits),
            'visit_images' => $counts['visit_images'],
            'todo_images' => $counts['todo_images'],
        ]);
        $language = self::languageFromMeta($meta);
        $body = self::renderVisits($visits, $language, Localization::t($language, 'pdf.section.visits'));
        $html = self::wrapDocument(
            Localization::t($language, 'pdf.report.visit_title'),
            $meta,
            $body,
            $language
        );
        return self::writePdf($html);
    }

    public static function infrastructure(array $items, array $meta = []): string|WP_Error
    {
        self::$imageCache = [];
        self::$tempImagePaths = [];
        $language = self::languageFromMeta($meta);
        $body = '';
        if (empty($items)) {
            $body .= '<p class="muted">'
                . esc_html(Localization::t($language, 'pdf.no_infrastructure'))
                . '</p>';
        } else {
            $rows = '';
            foreach ($items as $item) {
                $name = esc_html($item['name'] ?? '');
                $quantity = esc_html($item['quantity'] ?? '');
                $image = self::imageTag(
                    $item['image'] ?? '',
                    self::INVENTORY_IMAGE_MAX,
                    self::INVENTORY_IMAGE_MAX,
                    'inventory-image',
                    'max-width:' . self::INVENTORY_IMAGE_MAX . 'px;max-height:' . self::INVENTORY_IMAGE_MAX . 'px;'
                        . 'width:auto;height:auto;'
                );
                $rows .= '<tr>'
                    . '<td>' . $name . '</td>'
                    . '<td>' . ($quantity === '' ? '-' : $quantity) . '</td>'
                    . '<td>' . ($image ?: '<span class="muted">'
                        . esc_html(Localization::t($language, 'pdf.no_image'))
                        . '</span>') . '</td>'
                    . '</tr>';
            }
            $body .= '<div class="section">'
                . '<h2>' . esc_html(Localization::t($language, 'pdf.section.infrastructure')) . '</h2>'
                . '<table class="data-table">'
                . '<thead><tr><th>'
                . esc_html(Localization::t($language, 'pdf.table.name'))
                . '</th><th>'
                . esc_html(Localization::t($language, 'pdf.table.quantity'))
                . '</th><th>'
                . esc_html(Localization::t($language, 'pdf.table.image'))
                . '</th></tr></thead>'
                . '<tbody>' . $rows . '</tbody>'
                . '</table>'
                . '</div>';
        }

        $html = self::wrapDocument(
            Localization::t($language, 'pdf.report.infrastructure_title'),
            $meta,
            $body,
            $language
        );
        return self::writePdf($html);
    }

    public static function analyses(array $analyses, array $meta = []): string|WP_Error
    {
        self::$imageCache = [];
        self::$tempImagePaths = [];
        $language = self::languageFromMeta($meta);
        [$body, $pdfPaths] = self::renderAnalyses(
            $analyses,
            $language,
            Localization::t($language, 'pdf.section.analyses')
        );
        $html = self::wrapDocument(
            Localization::t($language, 'pdf.report.analysis_title'),
            $meta,
            $body,
            $language
        );
        return self::writePdf($html, $pdfPaths);
    }

    public static function timeline(array $events, array $meta = []): string|WP_Error
    {
        self::$imageCache = [];
        self::$tempImagePaths = [];
        $language = self::languageFromMeta($meta);
        $visits = [];
        $analyses = [];

        foreach ($events as $event) {
            $type = (string) ($event['type'] ?? '');
            if ($type === 'visit') {
                $visits[] = self::normalizeVisitPayload($event['payload'] ?? [], $event);
            } elseif ($type === 'water_analysis' || $type === 'soil_analysis' || $type === 'sap_analysis') {
                $payload = is_array($event['payload'] ?? null) ? $event['payload'] : [];
                $analyses[] = [
                    'type' => $type,
                    'date' => $event['date'] ?? '',
                    'url' => $payload['url'] ?? '',
                ];
            }
        }

        $body = '';
        if (!empty($visits)) {
            $body .= self::renderVisits($visits, $language, Localization::t($language, 'pdf.section.visits'));
        }

        [$analysisBody, $pdfPaths] = self::renderAnalyses(
            $analyses,
            $language,
            Localization::t($language, 'pdf.section.analyses')
        );
        $body .= $analysisBody;

        if ($body === '') {
            $body = '<p class="muted">'
                . esc_html(Localization::t($language, 'pdf.no_timeline'))
                . '</p>';
        }

        $html = self::wrapDocument(
            Localization::t($language, 'pdf.report.timeline_title'),
            $meta,
            $body,
            $language
        );
        return self::writePdf($html, $pdfPaths);
    }

    public static function normalizeVisitPayload(array $payload, array $fallback = []): array
    {
        $todo = $payload['todo'] ?? $payload['todos'] ?? $fallback['todo'] ?? $fallback['todos'] ?? [];
        return [
            'id' => $fallback['id'] ?? null,
            'date' => sanitize_text_field((string) ($payload['date'] ?? $fallback['date'] ?? '')),
            'phenophase' => sanitize_text_field((string) ($payload['phenophase'] ?? '')),
            'note' => sanitize_textarea_field((string) ($payload['note'] ?? '')),
            'image' => esc_url_raw((string) ($payload['image'] ?? '')),
            'todo' => self::normalizeTodos($todo),
        ];
    }

    public static function normalizeTodos(mixed $raw): array
    {
        // The backend stores todos as JSON or arrays; normalize into a safe array for PDF rendering.
        if (is_string($raw)) {
            $decoded = json_decode($raw, true);
            $raw = is_array($decoded) ? $decoded : [];
        }
        if (!is_array($raw)) {
            return [];
        }

        $todos = [];
        foreach ($raw as $entry) {
            if (!is_array($entry)) {
                continue;
            }
            $images = $entry['images'] ?? $entry['image'] ?? [];
            if (is_string($images)) {
                $images = [$images];
            }
            if (!is_array($images)) {
                $images = [];
            }
            $normalizedImages = [];
            foreach ($images as $image) {
                if (is_array($image)) {
                    $normalizedImages[] = (string) ($image['url'] ?? '');
                } else {
                    $normalizedImages[] = (string) $image;
                }
            }
            $todos[] = [
                'name' => sanitize_text_field((string) ($entry['name'] ?? '')),
                'mark' => sanitize_text_field((string) ($entry['mark'] ?? '')),
                'comment' => sanitize_textarea_field((string) ($entry['comment'] ?? '')),
                'images' => array_values(array_filter(array_map('esc_url_raw', $normalizedImages))),
            ];
        }

        return $todos;
    }

    private static function renderVisits(array $visits, string $language, string $title): string
    {
        if (empty($visits)) {
            return '';
        }

        $rows = '';
        $index = 0;
        foreach ($visits as $visit) {
            $index++;
            $date = esc_html((string) ($visit['date'] ?? ''));
            $phenophase = esc_html((string) ($visit['phenophase'] ?? ''));
            $note = esc_html((string) ($visit['note'] ?? ''));
            $note = $note !== '' ? nl2br($note) : '';
            $imageBlock = self::linkedImageBlock(
                (string) ($visit['image'] ?? ''),
                self::VISIT_IMAGE_MAX,
                self::VISIT_IMAGE_MAX,
                'visit-image',
                Localization::t($language, 'pdf.image.open_full'),
                'width:100%;height:auto;'
            );
            $todos = $visit['todo'] ?? $visit['todos'] ?? [];
            $todoTable = self::renderTodoTable($todos, $language, true);

            $rows .= self::renderVisitRow(
                Localization::t($language, 'pdf.meta.date'),
                $date === '' ? '-' : $date
            );
            $rows .= self::renderVisitRow(
                Localization::t($language, 'pdf.meta.phenophase'),
                $phenophase === '' ? '-' : $phenophase
            );
            $rows .= self::renderVisitRow(
                Localization::t($language, 'pdf.section.todos'),
                $todoTable
            );
            $rows .= self::renderVisitRow(
                Localization::t($language, 'pdf.meta.note'),
                $note === '' ? '<span class="muted">'
                    . esc_html(Localization::t($language, 'pdf.meta.no_note'))
                    . '</span>' : $note
            );
            if ($imageBlock !== '') {
                $rows .= self::renderVisitRow(
                    Localization::t($language, 'pdf.table.image'),
                    $imageBlock
                );
            }

            if ($index < count($visits)) {
                $rows .= '<tr class="visit-divider"><td><div class="divider"></div></td></tr>';
            }
        }

        $body = '<div class="section"><h2>' . esc_html($title) . '</h2>'
            . '<table class="data-table visits-table">'
            . '<tbody>' . $rows . '</tbody></table></div>';

        return $body;
    }

    private static function renderVisitRow(string $label, string $valueHtml): string
    {
        return '<tr><td class="visit-row">'
            . '<div class="visit-label">' . esc_html($label) . '</div>'
            . '<div class="visit-value">' . $valueHtml . '</div>'
            . '</td></tr>';
    }

    private static function renderTodoTable(array $todos, string $language, bool $includeImages = true): string
    {
        if (empty($todos)) {
            return '<span class="muted">-</span>';
        }

        $rows = '';
        foreach ($todos as $todo) {
            $todoName = esc_html((string) ($todo['name'] ?? ''));
            $todoMark = esc_html((string) ($todo['mark'] ?? ''));
            $todoComment = esc_html((string) ($todo['comment'] ?? ''));
            $todoComment = $todoComment !== '' ? nl2br($todoComment) : '';
            $rows .= '<tr>'
                . '<td>' . ($todoName === '' ? '-' : $todoName) . '</td>'
                . '<td>' . ($todoMark === '' ? '-' : $todoMark) . '</td>'
                . '<td>' . ($todoComment === '' ? '-' : $todoComment) . '</td>';
            if ($includeImages) {
                $imageTags = self::renderImageSet($todo['images'] ?? [], $language, self::TODO_THUMB_MAX);
                if ($imageTags === '') {
                    $imageTags = '<span class="muted">'
                        . esc_html(Localization::t($language, 'pdf.no_images'))
                        . '</span>';
                }
                $rows .= '<td>' . $imageTags . '</td>';
            }
            $rows .= '</tr>';
        }

        $headers = '<th>' . esc_html(Localization::t($language, 'pdf.table.name')) . '</th>'
            . '<th>' . esc_html(Localization::t($language, 'pdf.table.mark')) . '</th>'
            . '<th>' . esc_html(Localization::t($language, 'pdf.table.comment')) . '</th>';
        if ($includeImages) {
            $headers .= '<th>' . esc_html(Localization::t($language, 'pdf.table.images')) . '</th>';
        }

        return '<table class="data-table todo-table">'
            . '<thead><tr>' . $headers . '</tr></thead><tbody>' . $rows . '</tbody></table>';
    }

    private static function renderAnalyses(array $analyses, string $language, string $title): array
    {
        if (empty($analyses)) {
            return ['', []];
        }

        $rows = '';
        $pdfPaths = [];
        foreach ($analyses as $analysis) {
            $type = self::analysisLabel((string) ($analysis['type'] ?? ''), $language);
            $date = esc_html((string) ($analysis['date'] ?? ''));
            $url = esc_url_raw((string) ($analysis['url'] ?? ''));
            $sourceCell = $url === '' ? '-' : esc_html($url);
            $attached = false;
            $anchor = '';

            if ($url !== '') {
                // Fetch source PDFs so we can append them after the generated report pages.
                $pdf = self::downloadFile($url);
                if (!is_wp_error($pdf) && self::isPdfFile($pdf)) {
                    $anchor = 'analysis-pdf-' . (count($pdfPaths) + 1);
                    $pdfPaths[$anchor] = $pdf;
                    $attached = true;
                    $size = file_exists($pdf) ? filesize($pdf) : false;
                    self::logDebug('analysis:pdf_attached', [
                        'url' => $url,
                        'path' => $pdf,
                        'size' => $size === false ? null : $size,
                    ]);
                } else {
                    $error = is_wp_error($pdf) ? $pdf->get_error_message() : 'not_pdf';
                    self::logDebug('analysis:pdf_skipped', [
                        'url' => $url,
                        'reason' => $error,
                    ]);
                }
            }

            if ($attached) {
                $label = esc_html(Localization::t($language, 'pdf.table.attached'));
                $sourceCell = '<a href="#' . esc_attr($anchor) . '">' . $label . ' '
                    . count($pdfPaths) . '</a>';
            }

            $rows .= '<tr>'
                . '<td>' . esc_html($type) . '</td>'
                . '<td>' . ($date === '' ? '-' : $date) . '</td>'
                . '<td>' . $sourceCell . '</td>'
                . '</tr>';
        }

        $body = '<div class="section"><h2>' . esc_html($title) . '</h2>'
            . '<table class="data-table">'
            . '<thead><tr><th>' . esc_html(Localization::t($language, 'pdf.table.type')) . '</th><th>'
            . esc_html(Localization::t($language, 'pdf.table.date')) . '</th><th>'
            . esc_html(Localization::t($language, 'pdf.table.source')) . '</th></tr></thead>'
            . '<tbody>' . $rows . '</tbody></table></div>'
            . '<p class="muted">' . esc_html(Localization::t($language, 'pdf.analyses.attached')) . '</p>'
            . '<div class="divider"></div>';

        return [$body, $pdfPaths];
    }

    private static function analysisLabel(string $type, string $language): string
    {
        return match ($type) {
            'water_analysis', 'water' => Localization::t($language, 'pdf.analysis.water'),
            'soil_analysis', 'soil' => Localization::t($language, 'pdf.analysis.soil'),
            'sap_analysis', 'sap' => Localization::t($language, 'pdf.analysis.sap'),
            default => $type !== '' ? ucwords(str_replace('_', ' ', $type)) : Localization::t($language, 'pdf.analysis.generic'),
        };
    }

    private static function renderImageSet(array $urls, string $language, int $maxSide): string
    {
        $tags = '';
        foreach ($urls as $url) {
            $tag = self::linkedImageBlock(
                (string) $url,
                $maxSide,
                $maxSide,
                'thumb',
                Localization::t($language, 'pdf.image.open_full'),
                'max-width:' . $maxSide . 'px;max-height:' . $maxSide . 'px;width:auto;height:auto;'
            );
            if ($tag !== '') {
                $tags .= '<div class="thumb-item">' . $tag . '</div>';
            }
        }
        if ($tags === '') {
            return '';
        }
        return '<div class="thumbs">' . $tags . '</div>';
    }

    private static function languageFromMeta(array $meta): string
    {
        $raw = $meta['language'] ?? '';
        return Localization::normalize_language((string) $raw);
    }

    private static function imageTag(
        string $url,
        int $width,
        int $height,
        string $class = '',
        string $style = ''
    ): string
    {
        $url = trim($url);
        if ($url === '') {
            return '';
        }
        if (str_starts_with($url, 'data:')) {
            $inlineStyle = $style !== '' ? $style : 'width:' . $width . 'px;height:' . $height . 'px;';
            return '<img class="' . esc_attr($class) . '" src="' . esc_attr($url) . '" '
                . 'style="' . esc_attr($inlineStyle) . '" />';
        }

        $safeUrl = self::sanitizeRemoteUrl($url);
        if ($safeUrl === '') {
            return '';
        }

        $source = self::imageSource($safeUrl, $width, $height);
        if ($source === '') {
            return '';
        }

        $inlineStyle = $style !== '' ? $style : 'width:' . $width . 'px;height:' . $height . 'px;';
        return '<img class="' . esc_attr($class) . '" src="' . esc_attr($source) . '" '
            . 'style="' . esc_attr($inlineStyle) . '" />';
    }

    private static function linkedImageBlock(
        string $url,
        int $maxWidth,
        int $maxHeight,
        string $class,
        string $linkText,
        string $style
    ): string {
        $image = self::imageTag($url, $maxWidth, $maxHeight, $class, $style);
        if ($image === '') {
            return '';
        }

        $safeUrl = self::sanitizeRemoteUrl($url);
        $linkLabel = esc_html($linkText);
        $target = $safeUrl !== '' ? ' target="_blank"' : '';
        $linkedImage = $safeUrl !== '' ? '<a href="' . esc_url($safeUrl) . '"' . $target . '>' . $image . '</a>' : $image;
        $link = $safeUrl !== ''
            ? '<a href="' . esc_url($safeUrl) . '"' . $target . '>' . $linkLabel . '</a>'
            : '';
        $linkHtml = $link !== '' ? '<div class="image-link">' . $link . '</div>' : '';

        return $linkedImage . $linkHtml;
    }

    private static function imageSource(string $url, int $targetWidth, int $targetHeight): string
    {
        $cacheKey = $url . '|' . $targetWidth . 'x' . $targetHeight;
        if (isset(self::$imageCache[$cacheKey])) {
            return self::$imageCache[$cacheKey] ?? '';
        }

        $local = self::localPathFromUrl($url);
        $variant = self::attachmentVariantPath($url, $targetWidth, $targetHeight);
        if ($variant !== '' && $variant !== $local) {
            $local = $variant;
            self::logDebug('image:variant', [
                'url' => $url,
                'path' => $variant,
            ]);
        }
        if ($local !== '' && file_exists($local) && is_readable($local)) {
            $resized = self::resizeForPdf($local, $targetWidth, $targetHeight);
            $path = $resized ?: $local;
            $size = file_exists($path) ? filesize($path) : false;
            self::logDebug('image:local', [
                'url' => $url,
                'path' => $path,
                'size' => $size === false ? null : $size,
            ]);
            if ($resized) {
                self::$tempImagePaths[] = $resized;
            }
            self::$imageCache[$cacheKey] = $path;
            return $path;
        }

        $tmp = self::downloadFile($url);
        if (is_wp_error($tmp)) {
            self::logDebug('image:download_failed', [
                'url' => $url,
                'error' => $tmp->get_error_message(),
            ]);
            self::$imageCache[$cacheKey] = '';
            return '';
        }

        $resized = self::resizeForPdf($tmp, $targetWidth, $targetHeight);
        $path = $resized ?: $tmp;
        $size = file_exists($path) ? filesize($path) : false;
        self::logDebug('image:download', [
            'url' => $url,
            'path' => $path,
            'size' => $size === false ? null : $size,
        ]);
        self::$tempImagePaths[] = $tmp;
        if ($resized) {
            self::$tempImagePaths[] = $resized;
        }
        self::$imageCache[$cacheKey] = $path;
        return $path;
    }

    private static function resizeForPdf(string $path, int $targetWidth, int $targetHeight): ?string
    {
        if (!function_exists('wp_get_image_editor')) {
            self::logDebug('image:resize_skip', ['reason' => 'no_editor']);
            return null;
        }
        $size = function_exists('getimagesize') ? @getimagesize($path) : false;
        if (is_array($size) && isset($size[0], $size[1])) {
            $width = (int) $size[0];
            $height = (int) $size[1];
            if ($width <= $targetWidth && $height <= $targetHeight) {
                return null;
            }
        }

        $editor = wp_get_image_editor($path);
        if (is_wp_error($editor)) {
            self::logDebug('image:resize_failed', [
                'path' => $path,
                'error' => $editor->get_error_message(),
            ]);
            return null;
        }

        if (method_exists($editor, 'set_quality')) {
            $quality = ($targetWidth <= 80 && $targetHeight <= 80) ? 70 : 80;
            $editor->set_quality($quality);
        }

        $editor->resize($targetWidth, $targetHeight, false);
        $tmp = self::tempFilePath() . '.jpg';
        $saved = $editor->save($tmp, 'image/jpeg');
        if (is_wp_error($saved)) {
            return null;
        }

        $newSize = file_exists($tmp) ? filesize($tmp) : false;
        self::logDebug('image:resized', [
            'path' => $tmp,
            'size' => $newSize === false ? null : $newSize,
            'target' => $targetWidth . 'x' . $targetHeight,
        ]);
        return $tmp;
    }

    private static function attachmentVariantPath(string $url, int $targetWidth, int $targetHeight): string
    {
        if (!function_exists('attachment_url_to_postid') || !function_exists('wp_get_attachment_image_src')) {
            return '';
        }

        $id = attachment_url_to_postid($url);
        if (!$id) {
            return '';
        }

        $size = 'medium';
        if ($targetWidth <= 80 && $targetHeight <= 80) {
            $size = 'thumbnail';
        } elseif ($targetWidth >= 900 || $targetHeight >= 900) {
            $size = 'large';
        }

        $src = wp_get_attachment_image_src($id, $size);
        if (!is_array($src) || empty($src[0])) {
            return '';
        }

        $path = self::localPathFromUrl((string) $src[0]);
        if ($path !== '' && file_exists($path) && is_readable($path)) {
            return $path;
        }

        return '';
    }


    private static function downloadFile(string $url): string|WP_Error
    {
        if (!function_exists('download_url')) {
            require_once ABSPATH . 'wp-admin/includes/file.php';
        }

        $local = self::localPathFromUrl($url);
        if ($local !== '') {
            $copied = self::copyLocalFile($local);
            if (!is_wp_error($copied)) {
                return $copied;
            }
        }

        $safeUrl = self::sanitizeRemoteUrl($url);
        if ($safeUrl === '') {
            return new WP_Error('invalid_url', 'Remote URL is not allowed.', ['status' => 400]);
        }

        // WordPress handles remote fetches through the HTTP API and returns a temp file.
        $result = download_url($safeUrl, 30);
        if (!is_wp_error($result)) {
            return $result;
        }

        // Local development only: self-signed certificates (this fetch does not block internal redirects).
        if (!self::isLocalEnvironment()) {
            return $result;
        }
        $fallback = self::downloadWithHttp($safeUrl);
        if (!is_wp_error($fallback)) {
            return $fallback;
        }

        return $result;
    }

    private static function isPdfFile(string $path): bool
    {
        if (!is_string($path) || $path === '' || !file_exists($path) || !is_readable($path)) {
            return false;
        }

        $handle = @fopen($path, 'rb');
        if ($handle === false) {
            return false;
        }
        $header = fread($handle, 4);
        fclose($handle);

        return $header === '%PDF';
    }

    /**
     * Sanitize remote URLs used for PDF/image downloads to avoid unsupported or
     * local schemes. Returns an empty string if the URL is not acceptable.
     */
    private static function sanitizeRemoteUrl(string $url): string
    {
        $trimmed = trim($url);
        if ($trimmed === '') {
            return '';
        }

        $validated = $trimmed;
        if (function_exists('wp_http_validate_url')) {
            $validatedResult = wp_http_validate_url($trimmed);
            if ($validatedResult !== false) {
                $validated = $validatedResult;
            } elseif (!self::isLocalEnvironment()) {
                return '';
            } else {
                // Local development: the site itself runs on a loopback host.
                $host = self::parseHost($trimmed);
                $homeHost = function_exists('home_url') ? self::parseHost(home_url()) : '';
                if ($host !== 'localhost' && $host !== '127.0.0.1' && $host !== $homeHost) {
                    return '';
                }
            }
        }

        $parts = function_exists('wp_parse_url') ? wp_parse_url($validated) : parse_url($validated);
        if (!is_array($parts) || empty($parts['scheme']) || empty($parts['host'])) {
            return '';
        }

        $scheme = strtolower((string) $parts['scheme']);
        if (!in_array($scheme, self::ALLOWED_REMOTE_SCHEMES, true)) {
            return '';
        }

        return $validated;
    }

    private static function isLocalEnvironment(): bool
    {
        return in_array(wp_get_environment_type(), ['local', 'development'], true);
    }

    private static function parseHost(string $url): string
    {
        $parts = function_exists('wp_parse_url') ? wp_parse_url($url) : parse_url($url);
        if (!is_array($parts)) {
            return '';
        }
        return (string) ($parts['host'] ?? '');
    }

    private static function downloadWithHttp(string $url): string|WP_Error
    {
        if (!function_exists('wp_remote_get')) {
            return new WP_Error('http_unavailable', 'HTTP API not available.', ['status' => 500]);
        }

        $args = [
            'timeout' => 30,
        ];
        $host = self::parseHost($url);
        if ($host === 'localhost' || $host === '127.0.0.1') {
            $args['sslverify'] = false;
        }

        $response = wp_remote_get($url, $args);
        if (is_wp_error($response)) {
            return $response;
        }

        $code = wp_remote_retrieve_response_code($response);
        if ($code < 200 || $code >= 300) {
            return new WP_Error('download_failed', 'Failed to download remote file.', ['status' => 400]);
        }

        $body = wp_remote_retrieve_body($response);
        if (!is_string($body) || $body === '') {
            return new WP_Error('download_failed', 'Downloaded file is empty.', ['status' => 400]);
        }

        $tmp = self::tempFilePath();
        if (file_put_contents($tmp, $body) === false) {
            return new WP_Error('download_failed', 'Failed to save downloaded file.', ['status' => 500]);
        }

        return $tmp;
    }

    private static function tempFilePath(): string
    {
        self::ensureFileHelpersLoaded();
        if (function_exists('wp_tempnam')) {
            $tmp = wp_tempnam('blueberry-download');
            if ($tmp) {
                return $tmp;
            }
        }

        return self::tempDir() . '/blueberry-download-' . uniqid('', true);
    }

    private static function localPathFromUrl(string $url): string
    {
        if (!function_exists('wp_get_upload_dir')) {
            return '';
        }

        $uploads = wp_get_upload_dir();
        $baseurl = (string) ($uploads['baseurl'] ?? '');
        $basedir = (string) ($uploads['basedir'] ?? '');
        if ($baseurl === '' || $basedir === '') {
            return '';
        }

        if (!str_starts_with($url, $baseurl)) {
            return '';
        }

        // realpath() resolves "../", so a URL cannot reach files outside the uploads folder.
        $path = realpath($basedir . substr($url, strlen($baseurl)));
        $root = realpath($basedir);
        if ($path === false || $root === false || !str_starts_with($path, $root . DIRECTORY_SEPARATOR)) {
            return '';
        }

        return $path;
    }

    private static function copyLocalFile(string $path): string|WP_Error
    {
        if (!file_exists($path) || !is_readable($path)) {
            return new WP_Error('file_missing', 'Local file is not readable.', ['status' => 400]);
        }

        $tmp = self::tempFilePath();
        $contents = file_get_contents($path);
        if ($contents === false) {
            return new WP_Error('file_missing', 'Local file could not be read.', ['status' => 500]);
        }
        if (file_put_contents($tmp, $contents) === false) {
            return new WP_Error('file_missing', 'Local file could not be copied.', ['status' => 500]);
        }

        return $tmp;
    }

    private static function wrapDocument(string $title, array $meta, string $body, string $language): string
    {
        $logo = self::logoDataUri();
        $plantation = esc_html((string) ($meta['plantation_name'] ?? ''));
        $generated = esc_html((string) ($meta['generated_at'] ?? current_time('Y-m-d H:i')));
        $title = esc_html($title);

        $header = '<div class="header">';
        if ($logo !== '') {
            $header .= '<img class="logo" src="' . esc_attr($logo) . '" alt="TakovoBerry" />';
        }
        $header .= '<div class="title">' . $title . '</div>';
        $header .= '<div class="meta">'
            . ($plantation !== ''
                ? esc_html(
                    Localization::t($language, 'pdf.header.plantation', ['name' => $plantation])
                ) . ' · '
                : '')
            . esc_html(Localization::t($language, 'pdf.header.generated', ['date' => $generated]))
            . '</div></div>';

        $footerLogo = $logo !== '' ? '<img class="footer-logo" src="' . esc_attr($logo) . '" alt="TakovoBerry" />' : '';
        $companyLabel = esc_html(Localization::t($language, 'pdf.footer.company'));
        $footer = '<htmlpagefooter name="bbfooter">'
            . '<table class="footer-table"><tr>'
            . '<td class="footer-left">'
            . '<div class="footer-company">' . $companyLabel . '</div>'
            . '<div class="footer-line"><span class="footer-label">Naziv</span> '
            . 'Zemljoradnicka zadruga Takovo berry Gornji Milanovac</div>'
            . '<div class="footer-line"><span class="footer-label">PIB</span> 111911360 · '
            . '<span class="footer-label">MB</span> 21568015</div>'
            . '<div class="footer-line"><span class="footer-label">Tel</span> 0637045600 · '
            . '<span class="footer-label">E-mail</span> takovoberry@gmail.com</div>'
            . '</td>'
            . '<td class="footer-center">' . $footerLogo . '</td>'
            . '<td class="footer-right"><div class="footer-page">{PAGENO}</div></td>'
            . '</tr></table>'
            . '</htmlpagefooter>'
            . '<sethtmlpagefooter name="bbfooter" value="on" page="2-" />';

        return '<!DOCTYPE html><html><head><meta charset="utf-8" />'
            . '<style>'
            . 'body{font-family:' . self::DEFAULT_FONT . ',sans-serif;font-size:12px;color:#1f2933;}'
            . '.header{text-align:center;margin-bottom:16px;}'
            . '.logo{width:160px;margin-bottom:6px;}'
            . '.title{font-size:20px;font-weight:700;margin-bottom:4px;}'
            . '.meta{font-size:10px;color:#52606d;}'
            . '.section{margin-top:12px;}'
            . '.section h2{font-size:15px;margin:0 0 6px;padding-bottom:4px;border-bottom:1px solid #d9e2ec;}'
            . '.subsection h3{font-size:13px;margin:10px 0 6px;color:#334e68;}'
            . '.data-table{width:100%;border-collapse:collapse;}'
            . '.data-table th{background:#f0f4f8;text-align:left;padding:6px;border-bottom:1px solid #d9e2ec;}'
            . '.data-table td{padding:6px;border-bottom:1px solid #edf2f7;vertical-align:top;}'
            . '.visits-table th,.visits-table td{vertical-align:top;}'
            . '.visits-table .visit-row{padding:10px;border-bottom:1px solid #e4e7eb;}'
            . '.visit-label{font-weight:600;color:#334e68;margin-bottom:4px;}'
            . '.visit-value{font-size:12px;}'
            . '.todo-table{width:100%;border-collapse:collapse;}'
            . '.todo-table th{background:#f8fafc;font-size:10px;padding:4px;border-bottom:1px solid #e4e7eb;}'
            . '.todo-table td{font-size:10px;padding:4px;border-bottom:1px solid #edf2f7;vertical-align:top;}'
            . '.meta-table{width:100%;border-collapse:collapse;margin-bottom:6px;}'
            . '.meta-table th{width:110px;text-align:left;color:#52606d;padding:4px 6px;}'
            . '.meta-table td{padding:4px 6px;}'
            . '.card{padding:10px;border:1px solid #e4e7eb;border-radius:8px;margin-bottom:12px;}'
            . '.thumbs{margin-top:4px;}'
            . '.thumb-item{display:inline-block;text-align:center;margin-right:6px;margin-bottom:6px;}'
            . '.thumb-item img{border-radius:6px;display:block;}'
            . '.image-link{font-size:8px;color:#52606d;margin-top:2px;text-align:center;}'
            . '.image-link a{color:#52606d;text-decoration:underline;}'
            . '.visit-image{border-radius:8px;margin-top:6px;width:100%;height:auto;display:block;}'
            . '.image-row{margin-top:6px;}'
            . '.divider{border-top:1px solid #cbd2d9;margin:14px 0;}'
            . '.muted{color:#9aa5b1;}'
            . '.footer-table{width:100%;border-top:1px solid #e4e7eb;padding-top:6px;font-size:8px;color:#52606d;}'
            . '.footer-left{width:46%;vertical-align:top;}'
            . '.footer-center{width:12%;text-align:center;vertical-align:middle;}'
            . '.footer-right{width:42%;text-align:right;vertical-align:top;}'
            . '.footer-logo{width:80px;}'
            . '.footer-company{font-weight:600;color:#334e68;margin-bottom:2px;}'
            . '.footer-line{line-height:1.2;}'
            . '.footer-label{font-weight:600;color:#334e68;}'
            . '.footer-page{font-size:9px;font-weight:600;color:#334e68;}'
            . '</style></head><body>' . $footer . $header . $body . '</body></html>';
    }

    private static function logoDataUri(): string
    {
        if (self::$logoDataUri !== null) {
            return self::$logoDataUri;
        }

        $path = BLUEBERRY_PLUGIN_DIR . self::LOGO_PATH;
        if (!file_exists($path)) {
            self::$logoDataUri = '';
            return '';
        }

        $contents = file_get_contents($path);
        if ($contents === false) {
            self::$logoDataUri = '';
            return '';
        }

        self::$logoDataUri = 'data:image/svg+xml;base64,' . base64_encode($contents);
        return self::$logoDataUri;
    }

    private static function writePdf(string $html, array $appendPdfPaths = []): string|WP_Error
    {
        try {
            self::logDebug('writePdf:start', [
                'html_length' => strlen($html),
                'append_count' => count($appendPdfPaths),
                'temp_dir' => self::tempDir(),
            ]);
            $mpdf = new Mpdf([
                'tempDir' => self::tempDir(),
                'default_font' => self::DEFAULT_FONT,
            ]);

            $parts = self::extractHtmlParts($html);
            if (is_array($parts)) {
                [$css, $body] = $parts;
                if ($css !== '') {
                    $mpdf->WriteHTML($css, HTMLParserMode::HEADER_CSS);
                }
                self::writeBodyInChunks($mpdf, $body);
            } else {
                $mpdf->WriteHTML($html);
            }

            if (!empty($appendPdfPaths)) {
                self::appendPdfFiles($mpdf, $appendPdfPaths);
            }

            $path = self::tempPdfPath();
            $mpdf->Output($path, Destination::FILE);
            $exists = file_exists($path);
            $size = $exists ? (filesize($path) ?: 0) : 0;
            self::logDebug('writePdf:output', [
                'path' => $path,
                'exists' => $exists,
                'size' => $size,
            ]);
            if (!$exists || $size === 0) {
                self::cleanupFiles(array_merge($appendPdfPaths, self::$tempImagePaths));
                return new WP_Error('pdf_generation_failed', 'PDF output file is missing or empty.', ['status' => 500]);
            }
            self::cleanupFiles(array_merge($appendPdfPaths, self::$tempImagePaths));
            return $path;
        } catch (\Throwable $error) {
            self::logDebug('writePdf:error', ['message' => $error->getMessage()]);
            self::cleanupFiles(array_merge($appendPdfPaths, self::$tempImagePaths));
            return new WP_Error('pdf_generation_failed', $error->getMessage(), ['status' => 500]);
        }
    }

    private static function appendPdfFiles(Mpdf $mpdf, array $paths): void
    {
        // FPDI is only available when mpdf is compiled with FPDI support.
        if (!method_exists($mpdf, 'setSourceFile')) {
            return;
        }

        foreach ($paths as $key => $path) {
            if (!is_string($path) || $path === '' || !file_exists($path)) {
                continue;
            }
            $anchor = is_string($key) ? $key : '';
            $pageCount = $mpdf->setSourceFile($path);
            for ($page = 1; $page <= $pageCount; $page++) {
                $mpdf->AddPage();
                if ($page === 1 && $anchor !== '') {
                    $mpdf->WriteHTML('<a name="' . esc_attr($anchor) . '"></a>');
                }
                $tplId = $mpdf->importPage($page);
                $mpdf->useTemplate($tplId);
            }
        }
    }

    private static function tempPdfPath(): string
    {
        self::ensureFileHelpersLoaded();
        if (function_exists('wp_tempnam')) {
            $tmp = wp_tempnam('blueberry-report');
            if ($tmp) {
                if (!str_ends_with($tmp, '.pdf')) {
                    if (str_ends_with($tmp, '.tmp')) {
                        $pdf = substr($tmp, 0, -4) . '.pdf';
                    } else {
                        $pdf = $tmp . '.pdf';
                    }
                    if (@rename($tmp, $pdf)) {
                        $tmp = $pdf;
                    } else {
                        @unlink($tmp);
                        $tmp = $pdf;
                    }
                }
                self::logDebug('tempPdfPath:wp_tempnam', ['path' => $tmp]);
                return $tmp;
            }
        }

        $fallback = self::tempDir() . '/blueberry-report-' . uniqid('', true) . '.pdf';
        self::logDebug('tempPdfPath:fallback', ['path' => $fallback]);
        return $fallback;
    }

    private static function cleanupFiles(array $paths): void
    {
        // Clean up downloaded PDFs or temporary files after PDF generation.
        foreach ($paths as $path) {
            if (is_string($path) && $path !== '' && file_exists($path)) {
                @unlink($path);
            }
        }
    }

    private static function extractHtmlParts(string $html): ?array
    {
        $css = '';
        $body = '';

        if (preg_match('/<style[^>]*>(.*?)<\\/style>/is', $html, $match)) {
            $css = $match[1];
        }

        if (preg_match('/<body[^>]*>(.*)<\\/body>/is', $html, $match)) {
            $body = $match[1];
        }

        if ($body === '') {
            return null;
        }

        return [$css, $body];
    }

    private static function writeBodyInChunks(Mpdf $mpdf, string $body): void
    {
        $chunks = self::splitHtmlBody($body, self::HTML_CHUNK_SIZE);
        self::logDebug('writePdf:chunks', ['count' => count($chunks)]);
        foreach ($chunks as $chunk) {
            if ($chunk === '') {
                continue;
            }
            $mpdf->WriteHTML($chunk, HTMLParserMode::HTML_BODY);
        }
    }


    private static function splitHtmlBody(string $body, int $maxSize): array
    {
        $parts = preg_split('/(?<=<\\/div>)/i', $body);
        if (!is_array($parts) || $parts === []) {
            return self::splitByTagBoundary($body, $maxSize);
        }

        $chunks = [];
        $current = '';
        foreach ($parts as $part) {
            if ($current !== '' && strlen($current) + strlen($part) > $maxSize) {
                $chunks[] = $current;
                $current = $part;
                continue;
            }
            $current .= $part;
        }
        if ($current !== '') {
            $chunks[] = $current;
        }

        $final = [];
        foreach ($chunks as $chunk) {
            if (strlen($chunk) <= $maxSize) {
                $final[] = $chunk;
                continue;
            }
            $final = array_merge($final, self::splitByTagBoundary($chunk, $maxSize));
        }

        return $final;
    }

    private static function splitByTagBoundary(string $html, int $maxSize): array
    {
        $chunks = [];
        $length = strlen($html);
        $offset = 0;
        while ($offset < $length) {
            $sliceLength = min($maxSize, $length - $offset);
            $slice = substr($html, $offset, $sliceLength);
            $cut = strrpos($slice, '>');
            if ($cut === false || $cut === 0) {
                $cut = $sliceLength;
            } else {
                $cut += 1;
            }
            $chunks[] = substr($html, $offset, $cut);
            $offset += $cut;
        }

        return $chunks;
    }

    private static function ensureFileHelpersLoaded(): void
    {
        if (!function_exists('wp_tempnam') || !function_exists('get_temp_dir')) {
            if (defined('ABSPATH')) {
                require_once ABSPATH . 'wp-admin/includes/file.php';
            }
        }
    }

    private static function tempDir(): string
    {
        self::ensureFileHelpersLoaded();

        $candidates = [];
        if (function_exists('get_temp_dir')) {
            $candidates[] = get_temp_dir();
        }

        if (function_exists('wp_upload_dir')) {
            $uploads = wp_upload_dir();
            $base = (string) ($uploads['basedir'] ?? '');
            if ($base !== '') {
                $candidates[] = rtrim($base, '/\\') . '/blueberry-temp';
            }
        }

        $candidates[] = sys_get_temp_dir();

        foreach ($candidates as $candidate) {
            $candidate = rtrim((string) $candidate, '/\\');
            if ($candidate === '') {
                continue;
            }
            if (!is_dir($candidate)) {
                if (function_exists('wp_mkdir_p')) {
                    wp_mkdir_p($candidate);
                } else {
                    @mkdir($candidate, 0775, true);
                }
            }
            if (is_dir($candidate) && is_writable($candidate)) {
                self::logDebug('tempDir:select', ['path' => $candidate]);
                return $candidate;
            }
        }

        $fallback = rtrim((string) sys_get_temp_dir(), '/\\');
        return $fallback !== '' ? $fallback : '.';
    }

    private static function countVisitImages(array $visits): array
    {
        $visitImages = 0;
        $todoImages = 0;

        foreach ($visits as $visit) {
            if (!is_array($visit)) {
                continue;
            }
            $visitImage = (string) ($visit['image'] ?? '');
            if (trim($visitImage) !== '') {
                $visitImages++;
            }

            $todos = $visit['todo'] ?? $visit['todos'] ?? [];
            if (!is_array($todos)) {
                continue;
            }
            foreach ($todos as $todo) {
                if (!is_array($todo)) {
                    continue;
                }
                $images = $todo['images'] ?? [];
                if (!is_array($images)) {
                    continue;
                }
                foreach ($images as $image) {
                    if (is_string($image) && trim($image) !== '') {
                        $todoImages++;
                    }
                }
            }
        }

        return [
            'visit_images' => $visitImages,
            'todo_images' => $todoImages,
        ];
    }

    private static function logDebug(string $message, array $context = []): void
    {
        if (!defined('WP_DEBUG') || !WP_DEBUG) {
            return;
        }

        $prefix = '[Blueberry PDF] ';
        if (!empty($context)) {
            $encoder = function_exists('wp_json_encode') ? 'wp_json_encode' : 'json_encode';
            $encoded = $encoder($context);
            if (is_string($encoded) && $encoded !== '') {
                $message .= ' ' . $encoded;
            }
        }

        error_log($prefix . $message);
    }
}
