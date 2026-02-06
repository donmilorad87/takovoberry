<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Plantation;
use Blueberry\Support\Localization;
use WP_Error;
use WP_REST_Request;

abstract class ResourceController
{
    protected static string $model;
    protected static string $plantationModel = Plantation::class;
    protected static array $fillable = [];
    protected static array $requiredOnCreate = [];
    protected static array $jsonFields = [];
    protected static array $urlFields = [];
    protected static array $boolFields = [];
    protected static array $intFields = [];
    protected static array $floatFields = [];
    protected static array $textAreaFields = [];
    protected static ?string $plantationParam = null;
    protected static int $jsonMaxLength = 50000;

    /**
     * List resources scoped to the authenticated user (and plantation if nested).
     */
    public static function index(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $query = static::$model::query()->where('wp_user', $user_id);
        $plantation_id = static::plantation_id_from_request($request);
        if (static::$plantationParam !== null && $plantation_id === null) {
            return new WP_Error(
                'invalid_request',
                Localization::t($language, 'api.plantation_id_required'),
                ['status' => 400]
            );
        }
        if ($plantation_id !== null) {
            $ownership = static::ensure_plantation_ownership($plantation_id, $user_id, $language);
            if (is_wp_error($ownership)) {
                return $ownership;
            }
            $query->where('plantation_id', $plantation_id);
        }

        $items = $query->orderBy('id', 'desc')->get();
        return $items->toArray();
    }

    /**
     * Create a new resource for the authenticated user.
     */
    public static function store(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        // Parse + sanitize payload fields based on the controller metadata.
        $data = static::data_from_request($request);
        $data = static::sanitize_data($data);
        if (is_wp_error($data)) {
            return $data;
        }

        $missing = static::missing_required($data, static::$requiredOnCreate);
        if (!empty($missing)) {
            return new WP_Error(
                'missing_fields',
                Localization::t(
                    $language,
                    'api.missing_fields',
                    ['fields' => implode(', ', $missing)]
                ),
                ['status' => 400]
            );
        }

        $plantation_id = static::plantation_id_from_request($request);
        if (static::$plantationParam !== null && $plantation_id === null) {
            return new WP_Error(
                'invalid_request',
                Localization::t($language, 'api.plantation_id_required'),
                ['status' => 400]
            );
        }
        if ($plantation_id !== null) {
            $ownership = static::ensure_plantation_ownership($plantation_id, $user_id, $language);
            if (is_wp_error($ownership)) {
                return $ownership;
            }
            $data['plantation_id'] = $plantation_id;
        }

        $data['wp_user'] = $user_id;

        $item = new static::$model();
        $item->fill($data);
        $item->save();

        return $item->toArray();
    }

    /**
     * Fetch a single resource by id for the authenticated user.
     */
    public static function show(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $id = (int) $request['id'];
        $item = static::$model::query()
            ->where('id', $id)
            ->where('wp_user', $user_id)
            ->first();

        if (!$item) {
            return new WP_Error(
                'not_found',
                Localization::t($language, 'api.resource_not_found'),
                ['status' => 404]
            );
        }

        return $item->toArray();
    }

    /**
     * Update an existing resource owned by the authenticated user.
     */
    public static function update(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $id = (int) $request['id'];
        $item = static::$model::query()
            ->where('id', $id)
            ->where('wp_user', $user_id)
            ->first();

        if (!$item) {
            return new WP_Error(
                'not_found',
                Localization::t($language, 'api.resource_not_found'),
                ['status' => 404]
            );
        }

        $data = static::data_from_request($request);
        $data = static::sanitize_data($data);
        if (is_wp_error($data)) {
            return $data;
        }

        unset($data['wp_user']);

        if (isset($data['plantation_id'])) {
            $target_id = (int) $data['plantation_id'];
            if ($target_id > 0) {
                $ownership = static::ensure_plantation_ownership($target_id, $user_id, $language);
                if (is_wp_error($ownership)) {
                    return $ownership;
                }
            }
        }

        $item->fill($data);
        $item->save();

        return $item->toArray();
    }

    /**
     * Delete a resource owned by the authenticated user.
     */
    public static function destroy(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $id = (int) $request['id'];
        $item = static::$model::query()
            ->where('id', $id)
            ->where('wp_user', $user_id)
            ->first();

        if (!$item) {
            return new WP_Error(
                'not_found',
                Localization::t($language, 'api.resource_not_found'),
                ['status' => 404]
            );
        }

        $item->delete();

        return [
            'deleted' => true,
            'id' => $id,
        ];
    }

    protected static function data_from_request(WP_REST_Request $request): array
    {
        // Support JSON bodies and form params across HTTP methods.
        $data = $request->get_json_params();
        if (!is_array($data) || empty($data)) {
            $data = $request->get_params();
        }
        if (!is_array($data)) {
            $data = [];
        }

        return $data;
    }

    protected static function sanitize_data(array $data): array|WP_Error
    {
        if (empty($data)) {
            return [];
        }

        // Only allow explicitly whitelisted fields to be written.
        $filtered = array_intersect_key($data, array_flip(static::$fillable));

        foreach ($filtered as $key => $value) {
            $normalized = static::normalize_field($key, $value);
            if (is_wp_error($normalized)) {
                return $normalized;
            }
            $filtered[$key] = $normalized;
        }

        return $filtered;
    }

    protected static function normalize_field(string $key, mixed $value): mixed
    {
        if ($value === null) {
            return null;
        }

        if (in_array($key, static::$jsonFields, true)) {
            return static::normalize_json($value, $key);
        }

        if (in_array($key, static::$urlFields, true)) {
            return esc_url_raw((string) $value);
        }

        if (in_array($key, static::$boolFields, true)) {
            return filter_var($value, FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
        }

        if (in_array($key, static::$intFields, true)) {
            return (int) $value;
        }

        if (in_array($key, static::$floatFields, true)) {
            return (float) $value;
        }

        if (in_array($key, static::$textAreaFields, true)) {
            return sanitize_textarea_field((string) $value);
        }

        return sanitize_text_field((string) $value);
    }

    protected static function normalize_json(mixed $value, string $field): string|WP_Error
    {
        $language = Localization::from_request();
        if ($value === '' || $value === null) {
            return '';
        }

        if (is_string($value)) {
            $decoded = json_decode($value, true);
            if ($decoded === null && json_last_error() !== JSON_ERROR_NONE) {
                return new WP_Error(
                    'invalid_json',
                    Localization::t($language, 'api.invalid_json', ['field' => $field]),
                    ['status' => 400]
                );
            }
        } elseif (is_array($value)) {
            $decoded = $value;
        } else {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.invalid_json', ['field' => $field]),
                ['status' => 400]
            );
        }

        $encoded = wp_json_encode($decoded, JSON_UNESCAPED_SLASHES);
        if ($encoded === false) {
            return new WP_Error(
                'invalid_json',
                Localization::t($language, 'api.invalid_json_encode', ['field' => $field]),
                ['status' => 400]
            );
        }

        if (strlen($encoded) > static::$jsonMaxLength) {
            return new WP_Error(
                'json_too_large',
                Localization::t($language, 'api.json_too_large', ['field' => $field]),
                ['status' => 400]
            );
        }

        return $encoded;
    }

    protected static function missing_required(array $data, array $required): array
    {
        $missing = [];
        foreach ($required as $field) {
            if (!array_key_exists($field, $data) || $data[$field] === '' || $data[$field] === null) {
                $missing[] = $field;
            }
        }
        return $missing;
    }

    protected static function plantation_id_from_request(WP_REST_Request $request): ?int
    {
        if (static::$plantationParam === null) {
            return null;
        }

        $raw = $request[static::$plantationParam] ?? null;
        if ($raw === null || $raw === '') {
            return null;
        }

        return (int) $raw;
    }

    protected static function ensure_plantation_ownership(
        int $plantation_id,
        int $user_id,
        string $language
    ): bool|WP_Error
    {
        // Enforce that nested resources are scoped to the current user's plantation.
        $plantation_model = static::$plantationModel;
        $plantation = $plantation_model::query()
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

        return true;
    }
}
