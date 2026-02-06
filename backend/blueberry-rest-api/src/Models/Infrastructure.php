<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class Infrastructure extends AbstractModel
{
    protected $table = 'blueberry_infrastructure';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'plantation_id',
        'name',
        'quantity',
        'image',
        'wp_user',
    ];
}
