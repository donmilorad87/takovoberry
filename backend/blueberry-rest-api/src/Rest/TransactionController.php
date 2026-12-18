<?php

declare(strict_types=1);

namespace Blueberry\Rest;

use Blueberry\Models\Transaction;

class TransactionController extends ResourceController {

	protected static string $model            = Transaction::class;
	protected static array $fillable          = array(
		'plantation_id',
		'date',
		'value',
		'description',
		'paid',
	);
	protected static array $requiredOnCreate  = array( 'date', 'value' );
	protected static array $floatFields       = array( 'value' );
	protected static array $boolFields        = array( 'paid' );
	protected static array $textAreaFields    = array( 'description' );
	protected static ?string $plantationParam = 'plantation_id';
}
