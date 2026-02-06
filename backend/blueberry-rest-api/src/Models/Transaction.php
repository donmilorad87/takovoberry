<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class Transaction extends AbstractModel
{
    protected $table = 'blueberry_transactions';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'plantation_id',
        'date',
        'value',
        'description',
        'paid',
        'wp_user',
    ];
}
