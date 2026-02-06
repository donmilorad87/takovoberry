<?php

declare(strict_types=1);

namespace Blueberry\Support;

use PHPMailer\PHPMailer\PHPMailer;

final class Mailer
{
    /**
     * Configure PHPMailer from plugin settings. This runs on every mail send
     * via the `phpmailer_init` hook, so keep it lightweight.
     */
    public static function configure(PHPMailer $phpmailer): void
    {
        $settings = Settings::mail_settings();
        $mailer = strtolower((string) ($settings['mailer'] ?? ''));
        if ($mailer !== 'smtp') {
            return;
        }

        $host = (string) ($settings['host'] ?? '');
        if ($host === '') {
            return;
        }

        $phpmailer->isSMTP();
        $phpmailer->Host = $host;
        $phpmailer->Port = (int) (($settings['port'] ?? '') ?: 587);

        $username = (string) ($settings['username'] ?? '');
        $password = (string) ($settings['password'] ?? '');
        $phpmailer->Username = $username;
        $phpmailer->Password = $password;
        $phpmailer->SMTPAuth = ($username !== '' || $password !== '');

        $encryption = (string) ($settings['encryption'] ?? '');
        if ($encryption === '') {
            $encryption = 'tls';
        }
        $encryptionLower = strtolower($encryption);
        if (in_array($encryptionLower, ['null', 'false', 'none', 'off'], true)) {
            $phpmailer->SMTPSecure = '';
            $phpmailer->SMTPAutoTLS = false;
        } else {
            $phpmailer->SMTPSecure = $encryption;
        }

        $from = (string) ($settings['from_address'] ?? '');
        $name = (string) ($settings['from_name'] ?? '');
        if ($from !== '') {
            $phpmailer->setFrom($from, $name !== '' ? $name : null);
        }
    }
}
