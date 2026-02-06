<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Infrastructure;

class InfrastructureController extends ResourceController
{
    protected static string $model = Infrastructure::class;
    protected static array $fillable = [
        'plantation_id',
        'name',
        'quantity',
        'image',
    ];
    protected static array $requiredOnCreate = ['name'];
    protected static array $floatFields = ['quantity'];
    protected static array $urlFields = ['image'];
    protected static ?string $plantationParam = 'plantation_id';
}
