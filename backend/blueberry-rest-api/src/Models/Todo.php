<?php

declare(strict_types=1);

namespace Blueberry\Models;

use Dbout\WpOrm\Orm\AbstractModel;

class Todo extends AbstractModel
{
    protected $table = 'blueberry_todos';
    protected $primaryKey = 'id';
    public $timestamps = true;

    protected $fillable = [
        'name',
        'wp_user',
    ];
}
