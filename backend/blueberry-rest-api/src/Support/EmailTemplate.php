<?php

declare(strict_types=1);

namespace Blueberry\Support;

final class EmailTemplate
{
    private const LOGO_PATH = '/assets/takovoberry-logo.svg';

    /**
     * Render the HTML email body using the TakovoBerry branding.
     */
    public static function render(
        string $recipientName,
        string $bodyText,
        string $subject,
        string $language
    ): string
    {
        $language = Localization::normalize_language($language);
        $name = trim($recipientName);
        $safeName = $name !== '' ? esc_html($name) : Localization::t($language, 'email.greeting_fallback');
        $safeBody = trim($bodyText);
        $bodyHtml = $safeBody !== ''
            ? '<p>' . nl2br(esc_html($safeBody)) . '</p>'
            : '';
        $safeSubject = trim($subject) !== ''
            ? esc_html($subject)
            : Localization::t($language, 'email.default_subject');

        $logo = self::logoDataUri();
        $logoTag = $logo !== ''
            ? '<img src="' . esc_attr($logo) . '" alt="TakovoBerry" style="width:180px;" />'
            : '<div style="font-size:20px;font-weight:700;color:#2b6f3e;">TakovoBerry</div>';

        return '<!DOCTYPE html><html><head><meta charset="utf-8" />'
            . '<style>'
            . 'body{margin:0;background:#f5f7fb;font-family:Arial,sans-serif;color:#1f2933;}'
            . '.container{max-width:640px;margin:24px auto;padding:0 16px;}'
            . '.card{background:#ffffff;border-radius:14px;box-shadow:0 10px 30px rgba(0,0,0,0.08);overflow:hidden;}'
            . '.header{padding:24px;text-align:center;background:linear-gradient(135deg,#e8f4ee,#ffffff);}'
            . '.content{padding:24px 28px;font-size:14px;line-height:1.6;}'
            . '.content h1{font-size:20px;margin:0 0 12px;color:#102a43;}'
            . '.footer{padding:20px 28px;border-top:1px solid #e4e7eb;background:#f9fafb;font-size:12px;color:#52606d;}'
            . '.signoff{margin-top:16px;font-weight:600;color:#102a43;}'
            . '.company{margin-top:12px;white-space:pre-line;}'
            . '</style>'
            . '</head><body><div class="container">'
            . '<div class="card">'
            . '<div class="header">' . $logoTag . '</div>'
            . '<div class="content">'
            . '<h1>' . $safeSubject . '</h1>'
            . '<p>' . esc_html(Localization::t($language, 'email.dear')) . ' ' . $safeName . ',</p>'
            . '<p>' . esc_html(Localization::t($language, 'email.body_intro')) . '</p>'
            . $bodyHtml
            . '<p class="signoff">'
            . esc_html(Localization::t($language, 'email.signoff'))
            . '<br/>TakovoBerry Team</p>'
            . '</div>'
            . '<div class="footer">'
            . '<strong>' . esc_html(Localization::t($language, 'email.company_info')) . '</strong><br/>'
            . '<div class="company">Naziv
Zemljoradnicka zadruga Takovo berry Gornji Milanovac
PIB
111911360
MB
21568015
Tel
0637045600
E-mail
takovoberry@gmail.com</div>'
            . '</div>'
            . '</div>'
            . '</div></body></html>';
    }

    private static function logoDataUri(): string
    {
        $path = BLUEBERRY_PLUGIN_DIR . self::LOGO_PATH;
        if (!file_exists($path)) {
            return '';
        }

        $contents = file_get_contents($path);
        if ($contents === false) {
            return '';
        }

        return 'data:image/svg+xml;base64,' . base64_encode($contents);
    }
}
