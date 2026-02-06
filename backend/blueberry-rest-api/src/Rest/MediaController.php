<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Support\Localization;
use WP_Error;
use WP_REST_Request;

class MediaController
{
    /**
     * Upload an image or PDF and register it as a WordPress attachment.
     */
    public static function upload(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $files = $request->get_file_params();
        if (empty($files)) {
            return new WP_Error('no_file', Localization::t($language, 'api.no_file'), ['status' => 400]);
        }

        $file = reset($files);
        if (!is_array($file) || empty($file['tmp_name'])) {
            return new WP_Error(
                'invalid_file',
                Localization::t($language, 'api.invalid_file'),
                ['status' => 400]
            );
        }

        // Only allow images and PDFs; the WordPress checker validates extension and mime.
        $check = wp_check_filetype_and_ext($file['tmp_name'], $file['name']);
        $mime = $check['type'] ?? '';
        if ($mime === '' || (!str_starts_with($mime, 'image/') && $mime !== 'application/pdf')) {
            return new WP_Error(
                'invalid_mime',
                Localization::t($language, 'api.invalid_mime'),
                ['status' => 400]
            );
        }

        require_once ABSPATH . 'wp-admin/includes/file.php';
        require_once ABSPATH . 'wp-admin/includes/image.php';

        $overrides = ['test_form' => false];
        $movefile = wp_handle_upload($file, $overrides);

        if (isset($movefile['error'])) {
            $message = is_string($movefile['error']) && $movefile['error'] !== ''
                ? $movefile['error']
                : Localization::t($language, 'api.upload_error');
            return new WP_Error('upload_error', $message, ['status' => 400]);
        }

        $attachment = [
            'guid' => $movefile['url'],
            'post_mime_type' => $movefile['type'],
            'post_title' => sanitize_file_name($file['name']),
            'post_content' => '',
            'post_status' => 'inherit',
            'post_author' => $user_id,
        ];

        $attach_id = wp_insert_attachment($attachment, $movefile['file']);
        if (!$attach_id || is_wp_error($attach_id)) {
            return new WP_Error(
                'attachment_error',
                Localization::t($language, 'api.attachment_error'),
                ['status' => 500]
            );
        }

        $attach_data = wp_generate_attachment_metadata($attach_id, $movefile['file']);
        wp_update_attachment_metadata($attach_id, $attach_data);

        return [
            'id' => (int) $attach_id,
            'url' => $movefile['url'],
        ];
    }
}
