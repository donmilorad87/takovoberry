<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class Visit extends AbstractModel
{
    protected $table = 'blueberry_visits';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'plantation_id',
        'date',
        'phenophase',
        'image',
        'todo',
        'note',
        'wp_user',
    ];
}
