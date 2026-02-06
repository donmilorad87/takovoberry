<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class SapAnalysis extends AbstractModel
{
    protected $table = 'blueberry_sap_analyses';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'plantation_id',
        'url',
        'date',
        'wp_user',
    ];
}
