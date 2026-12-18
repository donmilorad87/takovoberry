<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Infrastructure;

class InfrastructureController extends ResourceController {

	protected static string $model            = Infrastructure::class;
	protected static array $fillable          = array(
		'plantation_id',
		'name',
		'quantity',
		'image',
	);
	protected static array $requiredOnCreate  = array( 'name' );
	protected static array $floatFields       = array( 'quantity' );
	protected static array $urlFields         = array( 'image' );
	protected static ?string $plantationParam = 'plantation_id';
}
