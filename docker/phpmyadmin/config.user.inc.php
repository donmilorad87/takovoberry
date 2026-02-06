<?php

$cfg['ThemeManager'] = true;
$cfg['ThemeDefault'] = 'boodark';

$absolute = getenv('PMA_ABSOLUTE_URI');
if ($absolute !== false && $absolute !== '') {
    $cfg['PmaAbsoluteUri'] = rtrim($absolute, '/') . '/';
}
