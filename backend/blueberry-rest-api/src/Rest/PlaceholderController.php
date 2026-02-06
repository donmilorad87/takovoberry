<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use WP_Error;
use WP_REST_Request;

final class PlaceholderController
{
    public static function not_implemented(WP_REST_Request $request): WP_Error
    {
        return new WP_Error('not_implemented', 'Endpoint not implemented yet', ['status' => 501]);
    }
}
