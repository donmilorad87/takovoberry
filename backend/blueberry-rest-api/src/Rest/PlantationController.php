<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Plantation;
use Blueberry\Support\Localization;
use WP_Error;

class PlantationController extends ResourceController
{
    protected static string $model = Plantation::class;
    protected static array $fillable = [
        'name',
        'geo_location',
        'area',
        'type',
        'owner',
        'image',
        'todo_list',
    ];
    protected static array $requiredOnCreate = ['name'];
    protected static array $jsonFields = ['todo_list'];
    protected static array $urlFields = ['image'];

    protected static function normalize_json(mixed $value, string $field): string|WP_Error
    {
        if ($field !== 'todo_list') {
            return parent::normalize_json($value, $field);
        }

        $language = Localization::from_request();
        if ($value === '' || $value === null) {
            return '';
        }

        if (is_string($value)) {
            $decoded = json_decode($value, true);
            if ($decoded === null && json_last_error() !== JSON_ERROR_NONE) {
                return new WP_Error(
                    'invalid_json',
                    Localization::t($language, 'api.todo_list_invalid_json'),
                    ['status' => 400]
                );
            }
        } elseif (is_array($value)) {
            $decoded = $value;
        } else {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_list_invalid_array'),
                ['status' => 400]
            );
        }

        if (!is_array($decoded)) {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_list_invalid_array'),
                ['status' => 400]
            );
        }

        $normalized = array_values(array_map('intval', $decoded));
        $encoded = wp_json_encode($normalized, JSON_UNESCAPED_SLASHES);

        if ($encoded === false) {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_list_encode_failed'),
                ['status' => 400]
            );
        }

        if (strlen($encoded) > static::$jsonMaxLength) {
            return new WP_Error(
                'json_too_large',
                Localization::t($language, 'api.todo_list_too_large'),
                ['status' => 400]
            );
        }

        return $encoded;
    }
}
