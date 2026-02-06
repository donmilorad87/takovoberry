<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Transaction;

class TransactionController extends ResourceController
{
    protected static string $model = Transaction::class;
    protected static array $fillable = [
        'plantation_id',
        'date',
        'value',
        'description',
        'paid',
    ];
    protected static array $requiredOnCreate = ['date', 'value'];
    protected static array $floatFields = ['value'];
    protected static array $boolFields = ['paid'];
    protected static array $textAreaFields = ['description'];
    protected static ?string $plantationParam = 'plantation_id';
}
