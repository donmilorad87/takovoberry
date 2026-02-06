<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class SoilAnalysis extends AbstractModel
{
    protected $table = 'blueberry_soil_analyses';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'plantation_id',
        'url',
        'date',
        'wp_user',
    ];
}
