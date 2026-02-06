<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Plantation;
use Blueberry\Models\SapAnalysis;
use Blueberry\Models\SoilAnalysis;
use Blueberry\Models\Visit;
use Blueberry\Models\WaterAnalysis;
use Blueberry\Support\Localization;
use WP_Error;
use WP_REST_Request;

class TimelineController
{
    /**
     * Aggregates visits and analyses into a unified timeline.
     */
    public static string $plantationModel = Plantation::class;
    public static string $visitModel = Visit::class;
    public static string $waterAnalysisModel = WaterAnalysis::class;
    public static string $soilAnalysisModel = SoilAnalysis::class;
    public static string $sapAnalysisModel = SapAnalysis::class;

    public static function timeline(WP_REST_Request $request): array|WP_Error
    {
        $language = Localization::from_request($request);
        $user_id = Auth::user_id_from_request($request);
        if (is_wp_error($user_id)) {
            return $user_id;
        }

        $plantation_id = (int) ($request['plantation_id'] ?? 0);
        if ($plantation_id <= 0) {
            return new WP_Error(
                'invalid_request',
                Localization::t($language, 'api.plantation_id_required'),
                ['status' => 400]
            );
        }

        $plantation_model = self::$plantationModel;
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

        $events = [];

        // Visits
        $visit_model = self::$visitModel;
        $visits = $visit_model::query()
            ->where('plantation_id', $plantation_id)
            ->where('wp_user', $user_id)
            ->get();

        foreach ($visits as $visit) {
            $events[] = [
                'type' => 'visit',
                'date' => (string) $visit->date,
                'id' => (int) $visit->id,
                'payload' => [
                    'phenophase' => $visit->phenophase ?? null,
                    'note' => $visit->note ?? null,
                    'image' => $visit->image ?? null,
                    'todo' => $visit->todo ?? null,
                ],
            ];
        }

        // Water analyses
        $water_model = self::$waterAnalysisModel;
        $water = $water_model::query()
            ->where('plantation_id', $plantation_id)
            ->where('wp_user', $user_id)
            ->get();

        foreach ($water as $item) {
            $events[] = [
                'type' => 'water_analysis',
                'date' => (string) $item->date,
                'id' => (int) $item->id,
                'payload' => [
                    'url' => $item->url,
                ],
            ];
        }

        // Soil analyses
        $soil_model = self::$soilAnalysisModel;
        $soil = $soil_model::query()
            ->where('plantation_id', $plantation_id)
            ->where('wp_user', $user_id)
            ->get();

        foreach ($soil as $item) {
            $events[] = [
                'type' => 'soil_analysis',
                'date' => (string) $item->date,
                'id' => (int) $item->id,
                'payload' => [
                    'url' => $item->url,
                ],
            ];
        }

        // SAP analyses
        $sap_model = self::$sapAnalysisModel;
        $sap = $sap_model::query()
            ->where('plantation_id', $plantation_id)
            ->where('wp_user', $user_id)
            ->get();

        foreach ($sap as $item) {
            $events[] = [
                'type' => 'sap_analysis',
                'date' => (string) $item->date,
                'id' => (int) $item->id,
                'payload' => [
                    'url' => $item->url,
                ],
            ];
        }

        // Sort by date descending for the timeline view.
        usort($events, function (array $a, array $b): int {
            $aTime = strtotime($a['date'] ?? '') ?: 0;
            $bTime = strtotime($b['date'] ?? '') ?: 0;
            return $bTime <=> $aTime;
        });

        return $events;
    }
}
