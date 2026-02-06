<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class Plantation extends AbstractModel
{
    protected $table = 'blueberry_plantations';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'name',
        'geo_location',
        'area',
        'type',
        'owner',
        'image',
        'todo_list',
        'wp_user',
    ];
}
