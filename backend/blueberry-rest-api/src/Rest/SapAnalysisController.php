<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\SapAnalysis;

class SapAnalysisController extends ResourceController {

	protected static string $model            = SapAnalysis::class;
	protected static array $fillable          = array(
		'plantation_id',
		'url',
		'date',
	);
	protected static array $requiredOnCreate  = array( 'url', 'date' );
	protected static array $urlFields         = array( 'url' );
	protected static ?string $plantationParam = 'plantation_id';
}
