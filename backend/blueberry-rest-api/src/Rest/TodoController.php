<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Todo;

class TodoController extends ResourceController {

	protected static string $model           = Todo::class;
	protected static array $fillable         = array( 'name' );
	protected static array $requiredOnCreate = array( 'name' );
}
