<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Visit;
use Blueberry\Support\Localization;
use WP_Error;

class VisitController extends ResourceController
{
    // Visit-specific JSON normalization ensures the todo list is always an array of entries.
    protected static string $model = Visit::class;
    protected static array $fillable = [
        'plantation_id',
        'date',
        'phenophase',
        'image',
        'todo',
        'note',
    ];
    protected static array $requiredOnCreate = ['date'];
    protected static array $jsonFields = ['todo'];
    protected static array $textAreaFields = ['note'];
    protected static array $urlFields = ['image'];
    protected static ?string $plantationParam = 'plantation_id';

    protected static function normalize_json(mixed $value, string $field): string|WP_Error
    {
        if ($field !== 'todo') {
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
                    Localization::t($language, 'api.todo_invalid_json'),
                    ['status' => 400]
                );
            }
        } elseif (is_array($value)) {
            $decoded = $value;
        } else {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_invalid_json'),
                ['status' => 400]
            );
        }

        if (!is_array($decoded)) {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_invalid_array'),
                ['status' => 400]
            );
        }

        $normalized = [];
        foreach ($decoded as $entry) {
            if (!is_array($entry)) {
                continue;
            }
            if (isset($entry['immage']) && !isset($entry['image'])) {
                $entry['image'] = $entry['immage'];
                unset($entry['immage']);
            }
            if (isset($entry['image']) && is_string($entry['image'])) {
                $entry['image'] = [$entry['image']];
            }
            $normalized[] = $entry;
        }

        $encoded = wp_json_encode($normalized, JSON_UNESCAPED_SLASHES);
        if ($encoded === false) {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.todo_encode_failed'),
                ['status' => 400]
            );
        }

        if (strlen($encoded) > static::$jsonMaxLength) {
            return new WP_Error(
                'json_too_large',
                Localization::t($language, 'api.todo_too_large'),
                ['status' => 400]
            );
        }

        return $encoded;
    }
}
