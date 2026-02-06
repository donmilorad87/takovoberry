<?php

declare(strict_types=1);

namespace Blueberry\Admin;

use Blueberry\Support\Localization;
use Blueberry\Support\Settings;

final class Dashboard
{
    /**
     * Register the top-level Blueberry admin menu.
     */
    public static function register(): void
    {
        $language = Localization::from_cookie();
           // --- Full SVG (your original) ---
    $svg = <<<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" id="Layer_1" x="0px" y="0px" viewBox="327.71 25.99 266.16 223.37" xml:space="preserve">
  <path fill="#4765AD" d="M422.33,156.99c0-38.78,24.44-71.88,58.69-84.93c-12.95-27.21-40.6-46.07-72.72-46.07  c-44.51,0-80.59,36.08-80.59,80.59c0,44.51,36.08,80.58,80.59,80.58c6.36,0,12.53-0.81,18.47-2.21  C423.92,176.14,422.33,166.75,422.33,156.99z"/>
  <path fill="#4765AD" d="M593.87,156.99c0,44.5-36.08,80.58-80.58,80.58c-44.5,0-80.58-36.08-80.58-80.58  c0-44.51,36.08-80.58,80.58-80.58C557.79,76.41,593.87,112.49,593.87,156.99z"/>
  <path fill="#28397B" d="M538.84,156.99c-0.72,0-1.44-0.17-2.09-0.51l-11.39-6l-11.38,6c-1.51,0.78-3.34,0.65-4.71-0.35  c-1.38-1-2.08-2.69-1.79-4.38l2.17-12.69l-9.21-8.98c-1.22-1.2-1.65-2.97-1.14-4.59c0.53-1.61,1.93-2.8,3.61-3.05l12.74-1.84  l5.69-11.54c0.76-1.53,2.31-2.49,4.01-2.49c1.71,0,3.26,0.96,4.01,2.49l5.7,11.54l12.74,1.84c1.68,0.25,3.08,1.44,3.61,3.05  c0.53,1.63,0.09,3.4-1.13,4.59l-9.22,8.98l2.18,12.69c0.29,1.68-0.39,3.38-1.78,4.38C540.69,156.71,539.77,156.99,538.84,156.99  L538.84,156.99z"/>
  <path fill="#28397B" d="M381.68,126.83c-0.72,0-1.44-0.18-2.09-0.51l-11.38-5.99l-11.39,5.99c-1.5,0.79-3.33,0.66-4.71-0.34  c-1.38-1-2.08-2.7-1.78-4.38l2.17-12.68l-9.22-8.98c-1.22-1.19-1.66-2.97-1.13-4.59c0.52-1.61,1.93-2.8,3.6-3.04l12.75-1.85  l5.69-11.53c0.76-1.53,2.31-2.5,4.02-2.5c1.7,0,3.25,0.96,4.01,2.5l5.7,11.53l12.73,1.85c1.68,0.24,3.1,1.43,3.61,3.04  c0.53,1.63,0.09,3.4-1.12,4.59l-9.23,8.98l2.18,12.68c0.3,1.68-0.39,3.38-1.77,4.38C383.52,126.53,382.6,126.83,381.68,126.83  L381.68,126.83z"/>
  <path fill="#B5CE61" d="M383.9,249.05c13.36,0.31,26.79-4.6,36.96-14.79c10.2-10.18,15.09-23.62,14.79-36.96  c-13.34-0.31-26.79,4.58-36.96,14.78C388.5,222.27,383.6,235.7,383.9,249.05z"/>
  <path fill="#B5CE61" d="M467.32,249.06c0.19-8.16-2.8-16.39-9.03-22.6c-6.23-6.23-14.44-9.23-22.61-9.04  c-0.19,8.16,2.81,16.37,9.04,22.6C450.94,246.25,459.17,249.24,467.32,249.06z"/>
</svg>
SVG;

    // Optional (recommended): strip whitespace/newlines to make the data URI smaller/cleaner.
    $svg = preg_replace('/\s+/', ' ', trim($svg));

    // Build the data URI for WordPress admin menu icon.
    $icon = 'data:image/svg+xml;base64,' . base64_encode($svg);
       
        add_menu_page(
            Localization::t($language, 'plugin.title'),
            Localization::t($language, 'plugin.title'),
            'manage_options',
            'blueberry-dashboard',
            [self::class, 'render'],
            $icon
        );
    }

    public static function render(): void
    {
        if (!current_user_can('manage_options')) {
            wp_die(Localization::t(Localization::from_cookie(), 'plugin.tests.unauthorized'));
        }

        $language = Localization::from_cookie();
        // Tabs: configuration, API documentation, user guide, and tests.
        $tab = isset($_GET['tab']) ? sanitize_text_field((string) $_GET['tab']) : 'config';
        $tab = in_array($tab, ['config', 'api', 'user', 'tests'], true) ? $tab : 'config';

        $notice = null;
        if ($tab === 'config' && $_SERVER['REQUEST_METHOD'] === 'POST') {
            check_admin_referer('blueberry_save_settings', 'blueberry_settings_nonce');
            $data = [
                'mailer' => $_POST['mail_mailer'] ?? '',
                'host' => $_POST['mail_host'] ?? '',
                'port' => $_POST['mail_port'] ?? '',
                'username' => $_POST['mail_username'] ?? '',
                'password' => $_POST['mail_password'] ?? '',
                'encryption' => $_POST['mail_encryption'] ?? '',
                'from_address' => $_POST['mail_from_address'] ?? '',
                'from_name' => $_POST['mail_from_name'] ?? '',
            ];
            Settings::update_mail_settings($data);
            if (isset($_POST['jwt_secret'])) {
                Settings::update_jwt_secret((string) $_POST['jwt_secret']);
            }
            $notice = Localization::t($language, 'plugin.settings_saved');
        }

        $settings = Settings::mail_settings();
        $jwt_secret_set = Settings::jwt_secret() !== '';
        $base_url = rest_url('blueberry/v1');

        $theme_cookie = isset($_COOKIE['blueberry_theme']) ? sanitize_text_field((string) $_COOKIE['blueberry_theme']) : 'system';
        $theme_cookie = in_array($theme_cookie, ['light', 'dark', 'system'], true) ? $theme_cookie : 'system';

        echo '<div class="wrap blueberry-dashboard" data-theme="' . esc_attr($theme_cookie) . '">';
        self::render_theme_assets();
        echo '<div class="bb-header">';
        echo '<h1>' . esc_html(Localization::t($language, 'plugin.title')) . '</h1>';
        echo '<div class="bb-actions">';
        $lang_options = [
            [
                'code' => 'en',
                'label' => Localization::t($language, 'language.en'),
                'flag' => home_url('/wp-content/plugins/blueberry-rest-api/assets/flags/flag_us.svg'),
            ],
            [
                'code' => 'sr',
                'label' => Localization::t($language, 'language.sr'),
                'flag' => home_url('/wp-content/plugins/blueberry-rest-api/assets/flags/flag_rs.svg'),
            ],
        ];
        echo '<div class="bb-language">';
        echo '<span class="bb-theme-label">' . esc_html(Localization::t($language, 'plugin.language_label')) . '</span>';
        echo '<div class="bb-lang-flags" role="group" aria-label="' . esc_attr(Localization::t($language, 'language.title')) . '">';
        foreach ($lang_options as $option) {
            $active = $language === $option['code'] ? ' data-active="true"' : '';
            echo '<button type="button" class="bb-lang-flag" data-lang="' . esc_attr($option['code']) . '"'
                . ' aria-label="' . esc_attr($option['label']) . '" title="' . esc_attr($option['label']) . '"' . $active . '>';
            echo '<img src="' . esc_url($option['flag']) . '" alt="' . esc_attr($option['label']) . '" />';
            echo '</button>';
        }
        echo '</div>';
        echo '</div>';
        echo '<div class="bb-theme-toggle">';
        echo '<span class="bb-theme-label">' . esc_html(Localization::t($language, 'plugin.theme_label')) . '</span>';
        echo '<label class="bb-switch"><input type="checkbox" id="bb-theme-toggle" /><span></span></label>';
        echo '</div>';
        echo '</div>';
        echo '</div>';
        echo '<h2 class="nav-tab-wrapper">';
        echo '<a href="' . esc_url(admin_url('admin.php?page=blueberry-dashboard&tab=config')) . '" class="nav-tab ' . ($tab === 'config' ? 'nav-tab-active' : '') . '">'
            . esc_html(Localization::t($language, 'plugin.tab_config'))
            . '</a>';
        echo '<a href="' . esc_url(admin_url('admin.php?page=blueberry-dashboard&tab=api')) . '" class="nav-tab ' . ($tab === 'api' ? 'nav-tab-active' : '') . '">'
            . esc_html(Localization::t($language, 'plugin.tab_api'))
            . '</a>';
        echo '<a href="' . esc_url(admin_url('admin.php?page=blueberry-dashboard&tab=user')) . '" class="nav-tab ' . ($tab === 'user' ? 'nav-tab-active' : '') . '">'
            . esc_html(Localization::t($language, 'plugin.tab_user'))
            . '</a>';
        echo '<a href="' . esc_url(admin_url('admin.php?page=blueberry-dashboard&tab=tests')) . '" class="nav-tab ' . ($tab === 'tests' ? 'nav-tab-active' : '') . '">'
            . esc_html(Localization::t($language, 'plugin.tab_tests'))
            . '</a>';
        echo '</h2>';

        if ($notice) {
            echo '<div class="notice notice-success is-dismissible"><p>' . esc_html($notice) . '</p></div>';
        }

        if ($tab === 'config') {
            self::render_config_tab($settings, $jwt_secret_set, $language);
        } elseif ($tab === 'user') {
            self::render_user_tab($language);
        } elseif ($tab === 'tests') {
            self::render_tests_tab($language);
        } else {
            self::render_api_tab($base_url, $language);
        }

        echo '</div>';
    }

    private static function render_theme_assets(): void
    {
        echo '<style>
            .blueberry-dashboard{
              --bb-bg:#f5f7fb;
              --bb-surface:#ffffff;
              --bb-surface-strong:#f0f4f8;
              --bb-text:#102a43;
              --bb-text-muted:#52606d;
              --bb-border:#d9e2ec;
              --bb-accent:#2b6f3e;
              --bb-accent-weak:#e3f5ea;
              --bb-shadow:rgba(15,23,42,0.08);
              background:var(--bb-bg);
              color:var(--bb-text);
              padding:16px;
              border-radius:12px;
              box-shadow:0 12px 30px var(--bb-shadow);
            }
            .blueberry-dashboard[data-theme="dark"]{
              --bb-bg:#0f172a;
              --bb-surface:#111c2a;
              --bb-surface-strong:#182438;
              --bb-text:#e5e7eb;
              --bb-text-muted:#9aa5b1;
              --bb-border:#2a3a4a;
              --bb-accent:#53c57e;
              --bb-accent-weak:#1f3a2d;
              --bb-shadow:rgba(0,0,0,0.45);
            }
            @media (prefers-color-scheme: dark){
              .blueberry-dashboard[data-theme="system"]{
                --bb-bg:#0f172a;
                --bb-surface:#111c2a;
                --bb-surface-strong:#182438;
                --bb-text:#e5e7eb;
                --bb-text-muted:#9aa5b1;
                --bb-border:#2a3a4a;
                --bb-accent:#53c57e;
                --bb-accent-weak:#1f3a2d;
                --bb-shadow:rgba(0,0,0,0.45);
              }
            }
            .blueberry-dashboard h1,.blueberry-dashboard h2,.blueberry-dashboard h3{color:var(--bb-text);}
            .blueberry-dashboard p,.blueberry-dashboard .description{color:var(--bb-text-muted);}
            .blueberry-dashboard .nav-tab-wrapper{border-bottom:1px solid var(--bb-border);}
            .blueberry-dashboard .nav-tab{
              background:var(--bb-surface);
              color:var(--bb-text);
              border:1px solid var(--bb-border);
            }
            .blueberry-dashboard .nav-tab-active{
              background:var(--bb-surface-strong);
              color:var(--bb-accent);
              border-bottom:2px solid var(--bb-accent);
            }
            .blueberry-dashboard .widefat,
            .blueberry-dashboard .form-table{
              background:var(--bb-surface);
              color:var(--bb-text);
            }
            .blueberry-dashboard .form-table th,
            .blueberry-dashboard .form-table label{
              color:var(--bb-text);
            }
            .blueberry-dashboard .form-table td,
            .blueberry-dashboard .form-table .description{
              color:var(--bb-text-muted);
            }
            .blueberry-dashboard .striped>tbody>:nth-child(odd),
            .blueberry-dashboard ul.striped>:nth-child(odd){
              background-color:var(--bb-surface-strong);
            }
            .blueberry-dashboard .widefat th,
            .blueberry-dashboard .widefat td{
              border-color:var(--bb-border);
              color:var(--bb-text);
            }
            .blueberry-dashboard input[type="text"],
            .blueberry-dashboard input[type="password"]{
              background:var(--bb-surface);
              color:var(--bb-text);
              border-color:var(--bb-border);
            }
            .blueberry-dashboard select{
              background:var(--bb-surface-strong);
              color:var(--bb-text);
              border-color:var(--bb-border);
            }
            .blueberry-dashboard .notice{
              border-left-color:var(--bb-accent);
            }
            .bb-header{
              display:flex;
              align-items:center;
              justify-content:space-between;
              gap:12px;
              margin-bottom:12px;
            }
            .bb-actions{
              display:flex;
              align-items:center;
              gap:12px;
              flex-wrap:wrap;
            }
            .bb-language{
              display:flex;
              align-items:center;
              gap:8px;
              background:var(--bb-surface);
              padding:6px 10px;
              border-radius:999px;
              border:1px solid var(--bb-border);
            }
            .bb-lang-flags{
              display:flex;
              align-items:center;
              gap:6px;
            }
            .bb-lang-flag{
              background:var(--bb-surface-strong);
              border:1px solid var(--bb-border);
              border-radius:999px;
              padding:2px;
              width:34px;
              height:24px;
              display:flex;
              align-items:center;
              justify-content:center;
              cursor:pointer;
            }
            .bb-lang-flag img{
              height:16px;
              width:auto;
              display:block;
            }
            .bb-lang-flag[data-active="true"]{
              border-color:var(--bb-accent);
              box-shadow:0 0 0 2px var(--bb-accent-weak);
            }
            .bb-section{margin-top:20px;}
            .bb-card{background:var(--bb-surface);border:1px solid var(--bb-border);border-radius:14px;padding:16px;box-shadow:0 10px 22px var(--bb-shadow);}
            .bb-api-group{margin-bottom:18px;}
            .bb-api-table{width:100%;border-collapse:collapse;}
            .bb-api-table th{background:var(--bb-surface-strong);text-align:left;padding:10px;border-bottom:1px solid var(--bb-border);font-size:12px;}
            .bb-api-table td{padding:10px;border-bottom:1px solid var(--bb-border);vertical-align:top;}
            .bb-api-table tr[data-route-index]{cursor:pointer;}
            .bb-api-method{display:inline-block;padding:4px 8px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:0.02em;}
            .bb-api-method.GET{background:#e0f2fe;color:#0369a1;}
            .bb-api-method.POST{background:#dcfce7;color:#15803d;}
            .bb-api-method.PUT{background:#fef9c3;color:#b45309;}
            .bb-api-method.DELETE{background:#fee2e2;color:#b91c1c;}
            .bb-api-path{font-family:monospace;font-size:12px;color:var(--bb-text);}
            .bb-api-desc{color:var(--bb-text-muted);font-size:12px;}
            .bb-modal{position:fixed;inset:0;background:rgba(15,23,42,0.55);display:none;align-items:center;justify-content:center;z-index:9999;}
            .bb-modal[data-open="true"]{display:flex;}
            .bb-modal-card{width:min(880px,92vw);max-height:90vh;overflow:auto;background:var(--bb-surface);border-radius:16px;border:1px solid var(--bb-border);padding:20px;box-shadow:0 30px 60px rgba(15,23,42,0.3);}
            .bb-modal-header{display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;}
            .bb-modal-title{font-size:18px;font-weight:700;margin:0;}
            .bb-modal-close{background:transparent;border:none;font-size:20px;cursor:pointer;color:var(--bb-text);}
            .bb-modal-section{margin-top:14px;}
            .bb-modal-section > .bb-pill{margin-bottom:8px;display:inline-flex;}
            .bb-code{background:var(--bb-surface-strong);border:1px solid var(--bb-border);padding:10px;border-radius:10px;font-family:monospace;font-size:12px;white-space:pre-wrap;}
            .bb-pill{display:inline-block;padding:4px 8px;border-radius:999px;background:var(--bb-accent-weak);color:var(--bb-accent);font-size:11px;font-weight:600;margin-right:6px;}
            .bb-pill-row{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-top:6px;}
            .bb-doc-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:16px;}
            .bb-doc-card{background:var(--bb-surface-strong);border:1px solid var(--bb-border);border-radius:12px;padding:12px;text-align:center;}
            .bb-doc-card img{width:100%;height:auto;border-radius:8px;border:1px solid var(--bb-border);background:#fff;}
            .bb-test-output{background:var(--bb-surface-strong);border:1px solid var(--bb-border);padding:12px;border-radius:12px;font-family:monospace;font-size:12px;white-space:pre-wrap;max-height:300px;overflow:auto;}
            .bb-test-summary{display:flex;flex-wrap:wrap;gap:10px;margin:12px 0;}
            .bb-test-summary .bb-pill{margin-right:0;}
            .bb-test-table{width:100%;border-collapse:collapse;margin-top:12px;}
            .bb-test-table th{background:var(--bb-surface-strong);text-align:left;padding:8px;border-bottom:1px solid var(--bb-border);font-size:12px;}
            .bb-test-table td{padding:8px;border-bottom:1px solid var(--bb-border);vertical-align:top;font-size:12px;}
            .bb-test-status{font-weight:700;text-transform:uppercase;font-size:10px;letter-spacing:0.04em;}
            .bb-test-status.pass{color:#15803d;}
            .bb-test-status.fail{color:#b91c1c;}
            .bb-test-status.error{color:#b45309;}
            .bb-test-status.skipped{color:#64748b;}
            .bb-coverage-summary{display:flex;flex-wrap:wrap;gap:10px;margin:12px 0;}
            .bb-coverage-summary .bb-pill{margin-right:0;}
            .bb-coverage-table{width:100%;border-collapse:collapse;margin-top:12px;}
            .bb-coverage-table th{background:var(--bb-surface-strong);text-align:left;padding:8px;border-bottom:1px solid var(--bb-border);font-size:12px;}
            .bb-coverage-table td{padding:8px;border-bottom:1px solid var(--bb-border);vertical-align:top;font-size:12px;}
            .bb-theme-toggle{
              display:flex;
              align-items:center;
              gap:10px;
              background:var(--bb-surface);
              padding:6px 10px;
              border-radius:999px;
              border:1px solid var(--bb-border);
            }
            .bb-theme-label{font-size:12px;color:var(--bb-text-muted);}
            .bb-switch{
              position:relative;
              display:inline-block;
              width:44px;
              height:24px;
            }
            .bb-switch input{opacity:0;width:0;height:0;}
            .bb-switch span{
              position:absolute;
              cursor:pointer;
              inset:0;
              background:var(--bb-surface-strong);
              border-radius:999px;
              transition:0.2s;
              border:1px solid var(--bb-border);
            }
            .bb-switch span:before{
              content:"";
              position:absolute;
              height:18px;
              width:18px;
              left:3px;
              top:2px;
              background:var(--bb-accent);
              border-radius:50%;
              transition:0.2s;
            }
            .blueberry-dashboard[data-theme="dark"] .bb-switch span:before{
              transform:translateX(20px);
            }
            .blueberry-dashboard[data-theme="light"] .bb-switch span:before{
              transform:translateX(0);
            }
            @media (prefers-color-scheme: dark){
              .blueberry-dashboard[data-theme="system"] .bb-switch span:before{
                transform:translateX(20px);
              }
            }
          </style>';

        echo '<script>
          document.addEventListener("DOMContentLoaded", function () {
            const root = document.querySelector(".blueberry-dashboard");
            const toggle = document.getElementById("bb-theme-toggle");
            const languageButtons = document.querySelectorAll(".bb-lang-flag");
            if (!root || !toggle) return;

            const media = window.matchMedia("(prefers-color-scheme: dark)");
            const cookieName = "blueberry_theme";
            const languageCookie = "blueberry_language";

            function getCookie(name) {
              const value = `; ${document.cookie}`;
              const parts = value.split(`; ${name}=`);
              if (parts.length === 2) return parts.pop().split(";").shift();
              return "";
            }

            function setCookie(name, value) {
              document.cookie = `${name}=${value}; path=/; max-age=31536000`;
            }

            function resolveBrowserLanguage() {
              const raw = (navigator.language || "en").toLowerCase();
              if (raw.startsWith("sr") || raw.startsWith("rs")) return "sr";
              return "en";
            }

            function applyTheme(theme) {
              root.setAttribute("data-theme", theme);
              if (theme === "system") {
                toggle.checked = media.matches;
                return;
              }
              toggle.checked = theme === "dark";
            }

            function resolveSystemTheme() {
              return media.matches ? "dark" : "light";
            }

            const stored = getCookie(cookieName);
            const initialTheme = stored || "system";
            if (!stored) {
              setCookie(cookieName, "system");
            }
            applyTheme(initialTheme);

            if (languageButtons.length) {
              const storedLang = getCookie(languageCookie);
              const initialLang = storedLang || resolveBrowserLanguage();
              if (!storedLang) {
                setCookie(languageCookie, initialLang);
              }
              languageButtons.forEach((button) => {
                const code = button.getAttribute("data-lang");
                if (code === initialLang) {
                  button.setAttribute("data-active", "true");
                } else {
                  button.removeAttribute("data-active");
                }
                button.addEventListener("click", function () {
                  if (!code || code === getCookie(languageCookie)) return;
                  setCookie(languageCookie, code);
                  window.location.reload();
                });
              });
            }

            toggle.addEventListener("change", function () {
              const theme = toggle.checked ? "dark" : "light";
              setCookie(cookieName, theme);
              applyTheme(theme);
            });

            media.addEventListener("change", function () {
              if (getCookie(cookieName) === "system") {
                applyTheme("system");
              }
            });
          });
        </script>';
    }


    private static function render_config_tab(array $settings, bool $jwt_secret_set, string $language): void
    {
        // SMTP + JWT settings are stored in the blueberry_settings table.
        echo '<form method="post">';
        wp_nonce_field('blueberry_save_settings', 'blueberry_settings_nonce');

        echo '<table class="form-table" role="presentation">';
        self::password_row(Localization::t($language, 'plugin.jwt_secret'), 'jwt_secret', '');
        self::text_row(Localization::t($language, 'plugin.mail_mailer'), 'mail_mailer', $settings['mailer'], Localization::t($language, 'plugin.placeholder.mailer'));
        self::text_row(Localization::t($language, 'plugin.mail_host'), 'mail_host', $settings['host'], Localization::t($language, 'plugin.placeholder.host'));
        self::text_row(Localization::t($language, 'plugin.mail_port'), 'mail_port', $settings['port'], Localization::t($language, 'plugin.placeholder.port'));
        self::text_row(Localization::t($language, 'plugin.mail_username'), 'mail_username', $settings['username'], '');
        self::password_row(Localization::t($language, 'plugin.mail_password'), 'mail_password', '');
        self::text_row(
            Localization::t($language, 'plugin.mail_encryption'),
            'mail_encryption',
            $settings['encryption'],
            Localization::t($language, 'plugin.placeholder.encryption')
        );
        self::text_row(
            Localization::t($language, 'plugin.from_address'),
            'mail_from_address',
            $settings['from_address'],
            Localization::t($language, 'plugin.placeholder.from_address')
        );
        self::text_row(
            Localization::t($language, 'plugin.from_name'),
            'mail_from_name',
            $settings['from_name'],
            Localization::t($language, 'plugin.placeholder.from_name')
        );
        echo '</table>';

        $jwt_note = $jwt_secret_set
            ? Localization::t($language, 'plugin.jwt_secret_set')
            : Localization::t($language, 'plugin.jwt_secret_hint');
        echo '<p class="description">' . esc_html($jwt_note) . '</p>';
        echo '<p class="description">' . esc_html(Localization::t($language, 'plugin.mail_password_hint')) . '</p>';
        submit_button(Localization::t($language, 'plugin.save_settings'));
        echo '</form>';
    }

    private static function translate_group(string $group, string $language): string
    {
        $normalized = strtolower(trim($group));
        $map = [
            'auth' => 'api_doc.section.auth',
            'plantations' => 'api_doc.section.plantations',
            'todos' => 'api_doc.section.todos',
            'visits' => 'api_doc.section.visits',
            'infrastructure' => 'api_doc.section.infrastructure',
            'transactions' => 'api_doc.section.transactions',
            'water analyses' => 'api_doc.section.water_analyses',
            'soil analyses' => 'api_doc.section.soil_analyses',
            'sap analyses' => 'api_doc.section.sap_analyses',
            'timeline' => 'api_doc.section.timeline',
            'media' => 'api_doc.section.media',
            'email reports' => 'api_doc.section.email_reports',
            'general' => 'api_doc.section.general',
        ];
        if (isset($map[$normalized])) {
            return Localization::t($language, $map[$normalized]);
        }
        return $group;
    }

    private static function translate_route_description(array $route, string $language): string
    {
        $key = self::route_description_key($route);
        if ($key !== '') {
            $translated = Localization::t($language, $key);
            if ($translated !== $key) {
                return $translated;
            }
        }
        $desc = (string) ($route['description'] ?? '');
        if ($desc === '') {
            $desc = (string) ($route['name'] ?? '');
        }
        return $desc;
    }

    private static function route_description_key(array $route): string
    {
        $method = strtoupper((string) ($route['method'] ?? 'GET'));
        $path = strtolower((string) ($route['path'] ?? $route['url'] ?? ''));
        if ($path === '') {
            return '';
        }

        if (strpos($path, '/login') !== false && $method === 'POST') {
            return 'api_doc.auth.login';
        }
        if (preg_match('#/me$#', $path) && $method === 'GET') {
            return 'api_doc.auth.me';
        }

        if (strpos($path, '/emails/visits') !== false) {
            return 'api_doc.email.visits';
        }
        if (strpos($path, '/emails/infrastructure') !== false) {
            return 'api_doc.email.infrastructure';
        }
        if (strpos($path, '/emails/analyses') !== false) {
            return 'api_doc.email.analyses';
        }
        if (strpos($path, '/emails/timeline') !== false) {
            return 'api_doc.email.timeline';
        }

        if (strpos($path, '/timeline') !== false && $method === 'GET') {
            return 'api_doc.timeline.get';
        }
        if (strpos($path, '/media') !== false && $method === 'POST') {
            return 'api_doc.media.upload';
        }

        if (strpos($path, '/water-analyses') !== false) {
            return self::route_action_key('api_doc.analyses.water_', $method, $path, 'water_analysis_id');
        }
        if (strpos($path, '/soil-analyses') !== false) {
            return self::route_action_key('api_doc.analyses.soil_', $method, $path, 'soil_analysis_id');
        }
        if (strpos($path, '/sap-analyses') !== false) {
            return self::route_action_key('api_doc.analyses.sap_', $method, $path, 'sap_analysis_id');
        }

        if (strpos($path, '/visits') !== false) {
            return self::route_action_key('api_doc.visits.', $method, $path, 'visit_id');
        }
        if (strpos($path, '/todos') !== false) {
            return self::route_action_key('api_doc.todos.', $method, $path, 'todo_id');
        }
        if (strpos($path, '/infrastructure') !== false) {
            return self::route_action_key('api_doc.infrastructure.', $method, $path, 'infrastructure_id');
        }
        if (strpos($path, '/transactions') !== false) {
            return self::route_action_key('api_doc.transactions.', $method, $path, 'transaction_id');
        }
        if (strpos($path, '/plantations') !== false) {
            return self::route_action_key('api_doc.plantations.', $method, $path, 'plantation_id');
        }

        return '';
    }

    private static function route_action_key(string $prefix, string $method, string $path, string $id_placeholder): string
    {
        $has_id = strpos($path, '{{' . $id_placeholder . '}}') !== false;
        $action = match ($method) {
            'POST' => 'create',
            'PUT' => 'update',
            'DELETE' => 'delete',
            default => $has_id ? 'get' : 'list',
        };
        return $prefix . $action;
    }

    private static function render_api_tab(string $base_url, string $language): void
    {
        echo '<div class="bb-section bb-card">';
        echo '<p><strong>' . esc_html(Localization::t($language, 'plugin.base_url')) . ':</strong> '
            . esc_html($base_url) . '</p>';
        echo '<p>' . esc_html(Localization::t($language, 'plugin.auth_header_hint')) . '</p>';
        echo '<pre class="bb-code">' . esc_html(Localization::t($language, 'plugin.auth_header_example')) . '</pre>';
        echo '</div>';

        $routes = self::load_postman_routes();
        $localized_routes = [];
        foreach ($routes as $route) {
            if (!is_array($route)) {
                continue;
            }
            $route['group'] = self::translate_group((string) ($route['group'] ?? ''), $language);
            $route['description'] = self::translate_route_description($route, $language);
            $localized_routes[] = $route;
        }
        $routes = $localized_routes;

        echo '<div class="bb-section">';
        if (empty($routes)) {
            echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.api.postman_missing')) . '</p>';
            echo '</div>';
            return;
        }

        $current_group = '';
        foreach ($routes as $index => $route) {
            $group = $route['group'] ?? 'General';
            if ($group !== $current_group) {
                if ($current_group !== '') {
                    echo '</tbody></table></div>';
                }
                $current_group = $group;
                echo '<div class="bb-api-group bb-card">';
                echo '<h3>' . esc_html($group) . '</h3>';
                echo '<table class="bb-api-table">';
                echo '<thead><tr><th>' . esc_html(Localization::t($language, 'api_doc.table.method')) . '</th><th>' . esc_html(Localization::t($language, 'api_doc.table.path')) . '</th><th>' . esc_html(Localization::t($language, 'api_doc.table.description')) . '</th></tr></thead><tbody>';
            }
            $method = strtoupper((string) ($route['method'] ?? 'GET'));
            $path = esc_html((string) ($route['path'] ?? $route['url'] ?? ''));
            $desc = esc_html((string) ($route['description'] ?? ''));
            echo '<tr data-route-index="' . esc_attr((string) $index) . '" onclick="window.bbOpenRoute && window.bbOpenRoute(this)" role="button" tabindex="0">';
            echo '<td><span class="bb-api-method ' . esc_attr($method) . '">' . esc_html($method) . '</span></td>';
            echo '<td class="bb-api-path">' . $path . '</td>';
            echo '<td class="bb-api-desc">' . ($desc !== '' ? $desc : '-') . '</td>';
            echo '</tr>';
        }
        if ($current_group !== '') {
            echo '</tbody></table></div>';
        }
        echo '</div>';

        echo '<div class="bb-modal" id="bb-api-modal" aria-hidden="true">';
        echo '<div class="bb-modal-card">';
        echo '<div class="bb-modal-header">';
        echo '<h3 class="bb-modal-title" id="bb-api-modal-title">' . esc_html(Localization::t($language, 'plugin.api.route_details_title')) . '</h3>';
        echo '<button class="bb-modal-close" type="button" aria-label="' . esc_attr(Localization::t($language, 'plugin.api.close')) . '">&times;</button>';
        echo '</div>';
        echo '<div id="bb-api-modal-body"></div>';
        echo '</div></div>';

        echo '<script>';
        $api_labels = [
            'url' => Localization::t($language, 'plugin.api.url'),
            'url_variables' => Localization::t($language, 'plugin.api.url_variables'),
            'headers' => Localization::t($language, 'plugin.api.headers'),
            'body_raw' => Localization::t($language, 'plugin.api.body_raw'),
            'body_formdata' => Localization::t($language, 'plugin.api.body_formdata'),
            'body_urlencoded' => Localization::t($language, 'plugin.api.body_urlencoded'),
            'description' => Localization::t($language, 'plugin.api.description'),
            'key' => Localization::t($language, 'api_doc.table.key'),
            'value' => Localization::t($language, 'api_doc.table.value'),
            'type' => Localization::t($language, 'api_doc.table.type'),
        ];
        echo 'window.bbRoutes = ' . wp_json_encode($routes, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT) . ';';
        echo 'window.bbApiLabels = ' . wp_json_encode($api_labels, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT) . ';';
        echo 'window.bbCloseModal = function(){' .
            'var modal = document.getElementById("bb-api-modal");' .
            'if(!modal){return;}' .
            'modal.setAttribute("data-open","false");' .
            'modal.setAttribute("aria-hidden","true");' .
            '};';
        echo 'window.bbOpenRoute = function(row){' .
            'try{' .
            'if(!row){return;}' .
            'var index = row.getAttribute("data-route-index");' .
            'var routes = window.bbRoutes || [];' .
            'var route = routes[Number(index)];' .
            'if(!route){return;}' .
            'var modal = document.getElementById("bb-api-modal");' .
            'var body = document.getElementById("bb-api-modal-body");' .
            'var title = document.getElementById("bb-api-modal-title");' .
            'var labels = window.bbApiLabels || {};' .
            'if(!modal || !body || !title){return;}' .
            'title.textContent = (route.method || "GET") + " " + (route.path || route.url || "");' .
            'while(body.firstChild){body.removeChild(body.firstChild);}' .
            'var makeSection = function(label, content){var wrap=document.createElement("div");wrap.className="bb-modal-section";' .
            'var pill=document.createElement("div");pill.className="bb-pill";pill.textContent=label;wrap.appendChild(pill);' .
            'wrap.appendChild(content);return wrap;};' .
            'var codeBlock = function(text){var div=document.createElement("div");div.className="bb-code";div.textContent=text;return div;};' .
            'var table = function(headers, rows){var table=document.createElement("table");table.className="bb-api-table";' .
            'var thead=document.createElement("thead");var trh=document.createElement("tr");' .
            'headers.forEach(function(h){var th=document.createElement("th");th.textContent=h;trh.appendChild(th);});' .
            'thead.appendChild(trh);table.appendChild(thead);var tbody=document.createElement("tbody");' .
            'if(!rows.length){var tr=document.createElement("tr");var td=document.createElement("td");td.colSpan=headers.length;td.textContent="-";tr.appendChild(td);tbody.appendChild(tr);}' .
            'else{rows.forEach(function(row){var tr=document.createElement("tr");row.forEach(function(cell){var td=document.createElement("td");td.textContent=cell;tr.appendChild(td);});tbody.appendChild(tr);});}' .
            'table.appendChild(tbody);return table;};' .
            'body.appendChild(makeSection(labels.url || "URL", codeBlock(route.url || "")));' .
            'var vars = (route.url || "").match(/\\{\\{(.*?)\\}\\}/g) || [];' .
            'if(vars.length){var wrap=document.createElement("div");wrap.className="bb-pill-row";vars.forEach(function(v){var span=document.createElement("span");span.className="bb-pill";span.textContent=v.replace(/\\{|\\}/g,"");wrap.appendChild(span);});' .
            'body.appendChild(makeSection(labels.url_variables || "URL variables", wrap));}' .
            'var headers = Array.isArray(route.headers) ? route.headers : [];' .
            'body.appendChild(makeSection(labels.headers || "Headers", table([labels.key || "Key", labels.value || "Value"], headers.map(function(h){return [h.key || "", h.value || ""];}))));' .
            'if(route.body && route.body.mode === "raw" && route.body.raw){body.appendChild(makeSection(labels.body_raw || "Body (raw)", codeBlock(route.body.raw)));}' .
            'else if(route.body && route.body.mode === "formdata"){var fields = Array.isArray(route.body.fields) ? route.body.fields : [];' .
            'body.appendChild(makeSection(labels.body_formdata || "Body (form-data)", table([labels.key || "Key", labels.type || "Type", labels.value || "Value"], fields.map(function(f){return [f.key || "", f.type || "", f.value || ""];}))));}' .
            'else if(route.body && route.body.mode === "urlencoded"){var fields2 = Array.isArray(route.body.fields) ? route.body.fields : [];' .
            'body.appendChild(makeSection(labels.body_urlencoded || "Body (urlencoded)", table([labels.key || "Key", labels.value || "Value"], fields2.map(function(f){return [f.key || "", f.value || ""];}))));}' .
            'if(route.description){var desc=document.createElement("div");desc.className="bb-api-desc";desc.textContent=route.description;body.appendChild(makeSection(labels.description || "Description", desc));}' .
            'modal.setAttribute("data-open","true");modal.setAttribute("aria-hidden","false");' .
            '}catch(err){if(window.console && console.error){console.error(err);} }' .
            '};';
        echo 'document.addEventListener("click", function(event){' .
            'var target = event.target;' .
            'if(target && target.classList && target.classList.contains("bb-modal-close")){window.bbCloseModal();return;}' .
            'if(target && target.id === "bb-api-modal"){window.bbCloseModal();}' .
            '});';
        echo '</script>';
    }

    private static function render_user_tab(string $language): void
    {
        $asset_base = home_url('/wp-content/plugins/blueberry-rest-api/assets/user-docs');
        $images = [
            ['title' => Localization::t($language, 'plugin.user_doc.card_login'), 'file' => 'login.svg'],
            ['title' => Localization::t($language, 'plugin.user_doc.card_plantations'), 'file' => 'plantations.svg'],
            ['title' => Localization::t($language, 'plugin.user_doc.card_plantation_detail'), 'file' => 'plantation_detail.svg'],
            ['title' => Localization::t($language, 'plugin.user_doc.card_visits'), 'file' => 'visits.svg'],
            ['title' => Localization::t($language, 'plugin.user_doc.card_infrastructure'), 'file' => 'infrastructure.svg'],
            ['title' => Localization::t($language, 'plugin.user_doc.card_analyses'), 'file' => 'analyses.svg'],
        ];

        echo '<div class="bb-section bb-card">';
        echo '<h3>' . esc_html(Localization::t($language, 'plugin.user_doc_title')) . '</h3>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.user_doc_intro')) . '</p>';
        echo '<ul>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.user_doc_step_login')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.user_doc_step_select_plantation')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.user_doc_step_send_email')) . '</li>';
        echo '</ul>';
        echo '</div>';

        echo '<div class="bb-section bb-doc-grid">';
        foreach ($images as $image) {
            echo '<div class="bb-doc-card">';
            echo '<div class="bb-api-desc" style="margin-bottom:8px;">' . esc_html($image['title']) . '</div>';
            echo '<img src="' . esc_url($asset_base . '/' . $image['file']) . '" alt="' . esc_attr($image['title']) . '" />';
            echo '</div>';
        }
        echo '</div>';
    }

    private static function render_tests_tab(string $language): void
    {
        $nonce = wp_create_nonce('blueberry_run_phpunit');
        echo '<div class="bb-section bb-card">';
        echo '<h3>' . esc_html(Localization::t($language, 'plugin.tests.phpunit_title')) . '</h3>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.phpunit_description')) . '</p>';
        echo '<button class="button button-primary" type="button" id="bb-run-phpunit" data-nonce="' . esc_attr($nonce) . '">' . esc_html(Localization::t($language, 'plugin.tests.run_button')) . '</button>';
        echo '<div class="bb-test-summary" id="bb-test-summary"></div>';
        echo '<div id="bb-test-table-wrap"></div>';
        echo '<div style="margin-top:12px;" class="bb-test-output" id="bb-test-output">' . esc_html(Localization::t($language, 'plugin.tests.waiting')) . '</div>';
        echo '</div>';

        echo '<div class="bb-section bb-card">';
        echo '<h3>' . esc_html(Localization::t($language, 'plugin.tests.coverage_title')) . '</h3>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.coverage_description')) . '</p>';
        echo '<div class="bb-coverage-summary" id="bb-coverage-summary"></div>';
        echo '<div id="bb-coverage-table-wrap"></div>';
        echo '<div class="bb-api-desc" id="bb-coverage-message" style="margin-top:8px;"></div>';
        echo '</div>';

        echo '<div class="bb-section bb-card">';
        echo '<h3>' . esc_html(Localization::t($language, 'plugin.tests.flutter_title')) . '</h3>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.flutter_description')) . '</p>';
        echo '<ol>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.flutter_step_open')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.flutter_step_install')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.flutter_step_run')) . '</li>';
        echo '</ol>';
        echo '<div class="bb-code">cd frontend' . "\n" . 'flutter pub get' . "\n" . 'flutter test</div>';
        echo '</div>';

        echo '<div class="bb-section bb-card">';
        echo '<h3>' . esc_html(Localization::t($language, 'plugin.tests.e2e_title')) . '</h3>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.e2e_description')) . '</p>';
        echo '<ol>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.e2e_step_start')) . ' <code>flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics</code></li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.e2e_step_terminal')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.e2e_step_install')) . '</li>';
        echo '<li>' . esc_html(Localization::t($language, 'plugin.tests.e2e_step_run')) . '</li>';
        echo '</ol>';
        echo '<div class="bb-code">cd frontend' . "\n" . 'flutter run -d chrome --web-port=8085 --web-renderer html --enable-semantics' . "\n\n" . 'cd e2e' . "\n" . 'npm install' . "\n" . 'npm run test:e2e</div>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.e2e_hint_port')) . '</p>';
        echo '<p class="bb-api-desc">' . esc_html(Localization::t($language, 'plugin.tests.e2e_hint_env')) . '</p>';
        echo '</div>';

        $test_labels = [
            'running' => Localization::t($language, 'plugin.tests.running'),
            'waiting' => Localization::t($language, 'plugin.tests.waiting'),
            'no_output' => Localization::t($language, 'plugin.tests.no_output'),
            'summary' => [
                'status' => Localization::t($language, 'plugin.tests.summary.status'),
                'tests' => Localization::t($language, 'plugin.tests.summary.tests'),
                'assertions' => Localization::t($language, 'plugin.tests.summary.assertions'),
                'failures' => Localization::t($language, 'plugin.tests.summary.failures'),
                'errors' => Localization::t($language, 'plugin.tests.summary.errors'),
                'skipped' => Localization::t($language, 'plugin.tests.summary.skipped'),
                'warnings' => Localization::t($language, 'plugin.tests.summary.warnings'),
                'risky' => Localization::t($language, 'plugin.tests.summary.risky'),
                'time' => Localization::t($language, 'plugin.tests.summary.time'),
            ],
            'table' => [
                'status' => Localization::t($language, 'plugin.tests.table.status'),
                'test' => Localization::t($language, 'plugin.tests.table.test'),
                'class' => Localization::t($language, 'plugin.tests.table.class'),
                'time' => Localization::t($language, 'plugin.tests.table.time'),
                'message' => Localization::t($language, 'plugin.tests.table.message'),
            ],
            'status' => [
                'pass' => Localization::t($language, 'plugin.tests.status.pass'),
                'fail' => Localization::t($language, 'plugin.tests.status.fail'),
                'error' => Localization::t($language, 'plugin.tests.status.error'),
                'skipped' => Localization::t($language, 'plugin.tests.status.skipped'),
            ],
            'coverage' => [
                'status' => Localization::t($language, 'plugin.tests.coverage.status'),
                'statements' => Localization::t($language, 'plugin.tests.coverage.statements'),
                'covered' => Localization::t($language, 'plugin.tests.coverage.covered'),
                'percent' => Localization::t($language, 'plugin.tests.coverage.percent'),
                'file' => Localization::t($language, 'plugin.tests.coverage.file'),
                'methods' => Localization::t($language, 'plugin.tests.coverage.methods'),
                'branches' => Localization::t($language, 'plugin.tests.coverage.branches'),
                'message' => Localization::t($language, 'plugin.tests.coverage.message'),
                'not_available' => Localization::t($language, 'plugin.tests.coverage.not_available'),
            ],
        ];
        $test_labels_json = wp_json_encode($test_labels, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT);

        echo <<<JS
<script>
(function(){
  const runBtn = document.getElementById("bb-run-phpunit");
  const output = document.getElementById("bb-test-output");
  const summaryEl = document.getElementById("bb-test-summary");
  const tableWrap = document.getElementById("bb-test-table-wrap");
  const coverageSummary = document.getElementById("bb-coverage-summary");
  const coverageTableWrap = document.getElementById("bb-coverage-table-wrap");
  const coverageMessage = document.getElementById("bb-coverage-message");
  const labels = {$test_labels_json} || {};

  function clear(el){
    if (!el) return;
    while (el.firstChild) {
      el.removeChild(el.firstChild);
    }
  }

  function pill(text){
    const span = document.createElement("span");
    span.className = "bb-pill";
    span.textContent = text;
    return span;
  }

  function renderSummary(summary, exitCode){
    if (!summaryEl) return;
    clear(summaryEl);
    if (!summary) return;
    const status = summary.status || (exitCode === 0 ? "pass" : "fail");
    const items = [
      [labels.summary ? labels.summary.status : "Status", labels.status && labels.status[status] ? labels.status[status] : status],
      [labels.summary ? labels.summary.tests : "Tests", summary.tests],
      [labels.summary ? labels.summary.assertions : "Assertions", summary.assertions],
      [labels.summary ? labels.summary.failures : "Failures", summary.failures],
      [labels.summary ? labels.summary.errors : "Errors", summary.errors],
      [labels.summary ? labels.summary.skipped : "Skipped", summary.skipped],
      [labels.summary ? labels.summary.warnings : "Warnings", summary.warnings],
      [labels.summary ? labels.summary.risky : "Risky", summary.risky],
      [labels.summary ? labels.summary.time : "Time", summary.time ? summary.time + "s" : ""]
    ];
    items.forEach((pair) => {
      if (!pair) return;
      const label = pair[0];
      const value = pair[1];
      if (value === undefined || value === null || value === "") return;
      summaryEl.appendChild(pill(label + ": " + value));
    });
  }

  function renderTable(cases){
    if (!tableWrap) return;
    clear(tableWrap);
    if (!cases || !cases.length) return;

    const table = document.createElement("table");
    table.className = "bb-test-table";
    const thead = document.createElement("thead");
    const headRow = document.createElement("tr");
    const headerLabels = [
      labels.table ? labels.table.status : "Status",
      labels.table ? labels.table.test : "Test",
      labels.table ? labels.table.class : "Class",
      labels.table ? labels.table.time : "Time",
      labels.table ? labels.table.message : "Message"
    ];
    headerLabels.forEach((label) => {
      const th = document.createElement("th");
      th.textContent = label;
      headRow.appendChild(th);
    });
    thead.appendChild(headRow);
    table.appendChild(thead);

    const tbody = document.createElement("tbody");
    cases.forEach((row) => {
      const tr = document.createElement("tr");
      const status = (row.status || "pass").toLowerCase();

      const statusTd = document.createElement("td");
      const statusSpan = document.createElement("span");
      statusSpan.className = "bb-test-status " + status;
      statusSpan.textContent = labels.status && labels.status[status] ? labels.status[status] : status.toUpperCase();
      statusTd.appendChild(statusSpan);
      tr.appendChild(statusTd);

      const nameTd = document.createElement("td");
      nameTd.textContent = row.name || "";
      tr.appendChild(nameTd);

      const classTd = document.createElement("td");
      classTd.textContent = row.class_name || "";
      tr.appendChild(classTd);

      const timeTd = document.createElement("td");
      timeTd.textContent = row.time ? row.time + "s" : "";
      tr.appendChild(timeTd);

      const messageTd = document.createElement("td");
      messageTd.textContent = row.message || "";
      tr.appendChild(messageTd);

      tbody.appendChild(tr);
    });
    table.appendChild(tbody);
    tableWrap.appendChild(table);
  }

  function renderCoverage(overall, files){
    if (!coverageSummary || !coverageTableWrap || !coverageMessage) return;
    clear(coverageSummary);
    clear(coverageTableWrap);
    coverageMessage.textContent = "";

    if (!overall || !files || !files.length) {
      coverageMessage.textContent = labels.coverage && labels.coverage.not_available ? labels.coverage.not_available : "";
      return;
    }

    const items = [
      [labels.coverage ? labels.coverage.statements : "Statements", overall.statements],
      [labels.coverage ? labels.coverage.covered : "Covered", overall.covered],
      [labels.coverage ? labels.coverage.percent : "Percent", overall.percent ? overall.percent + "%" : ""],
      [labels.coverage ? labels.coverage.methods : "Methods", overall.methods],
      [labels.coverage ? labels.coverage.branches : "Branches", overall.branches]
    ];
    items.forEach((pair) => {
      const label = pair[0];
      const value = pair[1];
      if (value === undefined || value === null || value === "") return;
      coverageSummary.appendChild(pill(label + ": " + value));
    });

    const table = document.createElement("table");
    table.className = "bb-coverage-table";
    const thead = document.createElement("thead");
    const headRow = document.createElement("tr");
    const headers = [
      labels.coverage ? labels.coverage.file : "File",
      labels.coverage ? labels.coverage.statements : "Statements",
      labels.coverage ? labels.coverage.covered : "Covered",
      labels.coverage ? labels.coverage.percent : "Percent"
    ];
    headers.forEach((label) => {
      const th = document.createElement("th");
      th.textContent = label;
      headRow.appendChild(th);
    });
    thead.appendChild(headRow);
    table.appendChild(thead);

    const tbody = document.createElement("tbody");
    files.forEach((row) => {
      const tr = document.createElement("tr");
      const fileTd = document.createElement("td");
      fileTd.textContent = row.file || "";
      tr.appendChild(fileTd);

      const statementsTd = document.createElement("td");
      statementsTd.textContent = row.statements ?? "";
      tr.appendChild(statementsTd);

      const coveredTd = document.createElement("td");
      coveredTd.textContent = row.covered ?? "";
      tr.appendChild(coveredTd);

      const percentTd = document.createElement("td");
      percentTd.textContent = row.percent ? row.percent + "%" : "";
      tr.appendChild(percentTd);

      tbody.appendChild(tr);
    });
    table.appendChild(tbody);
    coverageTableWrap.appendChild(table);
  }

  async function run(){
    if (!output) return;
    output.textContent = labels.running || "Running PHPUnit...";
    clear(summaryEl);
    clear(tableWrap);
    if (coverageSummary) clear(coverageSummary);
    if (coverageTableWrap) clear(coverageTableWrap);
    if (coverageMessage) coverageMessage.textContent = "";

    const form = new URLSearchParams();
    form.append("action", "blueberry_run_phpunit");
    form.append("_ajax_nonce", runBtn && runBtn.dataset ? (runBtn.dataset.nonce || "") : "");

    try {
      const res = await fetch(ajaxurl, { method: "POST", body: form });
      const text = await res.text();
      let payload = null;
      try {
        payload = JSON.parse(text);
      } catch (_err) {
        payload = null;
      }

      if (payload && payload.data) {
        const data = payload.data;
        if (data.results) {
          renderSummary(data.results.summary || null, data.exit_code);
          renderTable(data.results.cases || null);
        }
        if (data.coverage) {
          renderCoverage(data.coverage.overall || null, data.coverage.files || null);
          if (data.coverage.message && coverageMessage) {
            coverageMessage.textContent = data.coverage.message;
          }
        }
        output.textContent = data.output || data.message || payload.message || text || (labels.no_output || "No output.");
      } else if (payload && payload.message) {
        output.textContent = payload.message || text || (labels.no_output || "No output.");
      } else {
        output.textContent = text || (labels.no_output || "No output.");
      }
    } catch (err) {
      output.textContent = err.toString();
    }
  }

  if (runBtn) {
    runBtn.addEventListener("click", run);
  }
})();
</script>
JS;
    }

    private static function load_postman_routes(): array
    {
        $path = BLUEBERRY_PLUGIN_DIR . '/assets/postman_collection.json';
        if (!file_exists($path)) {
            return [];
        }
        $contents = file_get_contents($path);
        if ($contents === false) {
            return [];
        }
        $collection = json_decode($contents, true);
        if (!is_array($collection)) {
            return [];
        }
        $items = $collection['item'] ?? [];
        if (!is_array($items)) {
            return [];
        }
        $routes = [];
        self::flatten_postman_items($items, '', $routes);
        return $routes;
    }

    private static function flatten_postman_items(array $items, string $group, array &$routes): void
    {
        foreach ($items as $item) {
            if (!is_array($item)) {
                continue;
            }
            if (isset($item['item']) && is_array($item['item'])) {
                $next_group = $item['name'] ?? $group;
                self::flatten_postman_items($item['item'], (string) $next_group, $routes);
                continue;
            }
            $request = $item['request'] ?? null;
            if (!is_array($request)) {
                continue;
            }
            $url = self::postman_url_to_string($request['url'] ?? '');
            $routes[] = [
                'group' => $group !== '' ? $group : 'General',
                'name' => (string) ($item['name'] ?? ''),
                'method' => (string) ($request['method'] ?? 'GET'),
                'url' => $url,
                'path' => self::postman_path_from_url($url),
                'headers' => self::normalize_postman_headers($request['header'] ?? []),
                'body' => self::normalize_postman_body($request['body'] ?? []),
                'description' => (string) ($item['description'] ?? $request['description'] ?? ''),
            ];
        }
    }

    private static function postman_url_to_string(mixed $url): string
    {
        if (is_string($url)) {
            return $url;
        }
        if (is_array($url) && isset($url['raw'])) {
            return (string) $url['raw'];
        }
        return '';
    }

    private static function postman_path_from_url(string $url): string
    {
        if ($url === '') {
            return '';
        }
        $parts = explode('/wp-json', $url, 2);
        if (count($parts) === 2) {
            return '/wp-json' . $parts[1];
        }
        return $url;
    }

    private static function normalize_postman_headers(mixed $headers): array
    {
        if (!is_array($headers)) {
            return [];
        }
        $normalized = [];
        foreach ($headers as $header) {
            if (!is_array($header)) {
                continue;
            }
            $normalized[] = [
                'key' => (string) ($header['key'] ?? ''),
                'value' => (string) ($header['value'] ?? ''),
            ];
        }
        return $normalized;
    }

    private static function normalize_postman_body(mixed $body): array
    {
        if (!is_array($body)) {
            return [];
        }
        $mode = (string) ($body['mode'] ?? '');
        if ($mode === 'raw') {
            return [
                'mode' => 'raw',
                'raw' => (string) ($body['raw'] ?? ''),
            ];
        }
        if ($mode === 'formdata') {
            $fields = [];
            foreach (($body['formdata'] ?? []) as $field) {
                if (!is_array($field)) {
                    continue;
                }
                $fields[] = [
                    'key' => (string) ($field['key'] ?? ''),
                    'type' => (string) ($field['type'] ?? ''),
                    'value' => (string) ($field['src'] ?? $field['value'] ?? ''),
                ];
            }
            return [
                'mode' => 'formdata',
                'fields' => $fields,
            ];
        }
        if ($mode === 'urlencoded') {
            $fields = [];
            foreach (($body['urlencoded'] ?? []) as $field) {
                if (!is_array($field)) {
                    continue;
                }
                $fields[] = [
                    'key' => (string) ($field['key'] ?? ''),
                    'value' => (string) ($field['value'] ?? ''),
                ];
            }
            return [
                'mode' => 'urlencoded',
                'fields' => $fields,
            ];
        }
        return [
            'mode' => $mode,
        ];
    }

    public static function run_phpunit(): void
    {
        $language = Localization::from_cookie();
        if (!current_user_can('manage_options')) {
            wp_send_json_error(['message' => Localization::t($language, 'plugin.tests.unauthorized')], 403);
        }
        check_ajax_referer('blueberry_run_phpunit');

        $cwd = BLUEBERRY_PLUGIN_DIR;
        $binary = $cwd . '/vendor/bin/phpunit';
        if (!file_exists($binary)) {
            wp_send_json_error(['message' => Localization::t($language, 'plugin.tests.phpunit_not_found')], 404);
        }
        $junit_path = wp_tempnam('blueberry-phpunit');
        $coverage_path = null;
        $coverage_enabled = extension_loaded('xdebug') || extension_loaded('pcov');
        if ($coverage_enabled) {
            $coverage_path = wp_tempnam('blueberry-coverage');
            if ($coverage_path) {
                @unlink($coverage_path);
            }
        }
        if ($junit_path) {
            @unlink($junit_path);
        }
        $cmd = $binary . ' --do-not-cache-result --colors=never';
        if ($junit_path) {
            $cmd .= ' --log-junit ' . escapeshellarg($junit_path);
        }
        if ($coverage_enabled && $coverage_path) {
            $cmd .= ' --coverage-clover ' . escapeshellarg($coverage_path);
        }

        $descriptor = [
            1 => ['pipe', 'w'],
            2 => ['pipe', 'w'],
        ];
        $env = $_ENV;
        if (!isset($env['PATH'])) {
            $env['PATH'] = getenv('PATH') ?: '/usr/local/bin:/usr/bin:/bin';
        }
        $env['XDEBUG_MODE'] = 'coverage';
        $process = proc_open($cmd, $descriptor, $pipes, $cwd, $env);
        if (!is_resource($process)) {
            wp_send_json_error(['message' => Localization::t($language, 'plugin.tests.phpunit_unable')], 500);
        }

        $output = stream_get_contents($pipes[1]);
        $error = stream_get_contents($pipes[2]);
        fclose($pipes[1]);
        fclose($pipes[2]);
        $exit = proc_close($process);

        $combined = trim((string) $output . "\n" . (string) $error);
        if ($combined === '') {
            $combined = Localization::t($language, 'plugin.tests.no_output_returned');
        }
        $results = [];
        if ($junit_path && file_exists($junit_path) && filesize($junit_path) > 0) {
            $results = self::parse_junit_report($junit_path);
            @unlink($junit_path);
        }
        $coverage = [];
        if ($coverage_enabled && $coverage_path && file_exists($coverage_path) && filesize($coverage_path) > 0) {
            $coverage = self::parse_coverage_report($coverage_path);
            @unlink($coverage_path);
        } elseif (!$coverage_enabled) {
            $coverage = [
                'message' => Localization::t($language, 'plugin.tests.coverage.not_available'),
            ];
        }
        wp_send_json_success([
            'output' => $combined,
            'exit_code' => $exit,
            'results' => $results,
            'coverage' => $coverage,
        ]);
    }

    private static function parse_junit_report(string $path): array
    {
        if (!file_exists($path) || !function_exists('simplexml_load_file')) {
            return [];
        }
        $xml = simplexml_load_file($path);
        if ($xml === false) {
            return [];
        }

        $summary = [
            'tests' => 0,
            'assertions' => 0,
            'failures' => 0,
            'errors' => 0,
            'skipped' => 0,
            'warnings' => 0,
            'risky' => 0,
            'time' => 0,
            'status' => 'pass',
        ];

        $root_name = $xml->getName();
        if ($root_name === 'testsuites') {
            $summary['tests'] = (int) ($xml['tests'] ?? 0);
            $summary['assertions'] = (int) ($xml['assertions'] ?? 0);
            $summary['failures'] = (int) ($xml['failures'] ?? 0);
            $summary['errors'] = (int) ($xml['errors'] ?? 0);
            $summary['skipped'] = (int) ($xml['skipped'] ?? 0);
            $summary['warnings'] = (int) ($xml['warnings'] ?? 0);
            $summary['risky'] = (int) ($xml['risky'] ?? 0);
            $summary['time'] = (float) ($xml['time'] ?? 0);
        } elseif ($root_name === 'testsuite') {
            $summary['tests'] = (int) ($xml['tests'] ?? 0);
            $summary['assertions'] = (int) ($xml['assertions'] ?? 0);
            $summary['failures'] = (int) ($xml['failures'] ?? 0);
            $summary['errors'] = (int) ($xml['errors'] ?? 0);
            $summary['skipped'] = (int) ($xml['skipped'] ?? 0);
            $summary['warnings'] = (int) ($xml['warnings'] ?? 0);
            $summary['risky'] = (int) ($xml['risky'] ?? 0);
            $summary['time'] = (float) ($xml['time'] ?? 0);
        }

        $cases = [];
        $case_nodes = $xml->xpath('//testcase');
        if (is_array($case_nodes)) {
            foreach ($case_nodes as $case) {
                $status = 'pass';
                $message = '';
                $type = '';

                if (isset($case->failure)) {
                    $status = 'fail';
                    $type = 'failure';
                    $node = $case->failure[0];
                    $message = (string) ($node['message'] ?? '');
                    if ($message === '') {
                        $message = trim((string) $node);
                    }
                } elseif (isset($case->error)) {
                    $status = 'error';
                    $type = 'error';
                    $node = $case->error[0];
                    $message = (string) ($node['message'] ?? '');
                    if ($message === '') {
                        $message = trim((string) $node);
                    }
                } elseif (isset($case->skipped)) {
                    $status = 'skipped';
                    $type = 'skipped';
                    $node = $case->skipped[0];
                    $message = (string) ($node['message'] ?? '');
                    if ($message === '') {
                        $message = trim((string) $node);
                    }
                }

                $cases[] = [
                    'name' => (string) ($case['name'] ?? ''),
                    'class_name' => (string) ($case['classname'] ?? $case['class'] ?? ''),
                    'status' => $status,
                    'time' => (string) ($case['time'] ?? ''),
                    'message' => $message,
                    'type' => $type,
                ];
            }
        }

        if ($summary['tests'] === 0 && count($cases) > 0) {
            $summary['tests'] = count($cases);
        }
        if ($summary['failures'] + $summary['errors'] > 0) {
            $summary['status'] = 'fail';
        }

        return [
            'summary' => $summary,
            'cases' => $cases,
        ];
    }

    private static function parse_coverage_report(string $path): array
    {
        if (!file_exists($path) || !function_exists('simplexml_load_file')) {
            return [];
        }
        $xml = simplexml_load_file($path);
        if ($xml === false) {
            return [];
        }

        $project = $xml->project ?? null;
        if (!$project) {
            return [];
        }

        $overall_metrics = $project->metrics ?? null;
        $overall = [
            'statements' => 0,
            'covered' => 0,
            'percent' => 0,
            'methods' => 0,
            'covered_methods' => 0,
            'branches' => 0,
            'covered_branches' => 0,
        ];

        if ($overall_metrics) {
            $overall['statements'] = (int) ($overall_metrics['statements'] ?? 0);
            $overall['covered'] = (int) ($overall_metrics['coveredstatements'] ?? 0);
            $overall['methods'] = (int) ($overall_metrics['methods'] ?? 0);
            $overall['covered_methods'] = (int) ($overall_metrics['coveredmethods'] ?? 0);
            $overall['branches'] = (int) ($overall_metrics['conditionals'] ?? 0);
            $overall['covered_branches'] = (int) ($overall_metrics['coveredconditionals'] ?? 0);
            $overall['percent'] = $overall['statements'] > 0
                ? round(($overall['covered'] / $overall['statements']) * 100, 2)
                : 0;
        }

        $files = [];
        foreach ($project->file as $file) {
            $metrics = $file->metrics ?? null;
            if (!$metrics) {
                continue;
            }
            $statements = (int) ($metrics['statements'] ?? 0);
            $covered = (int) ($metrics['coveredstatements'] ?? 0);
            $percent = $statements > 0 ? round(($covered / $statements) * 100, 2) : 0;
            $file_name = (string) ($file['name'] ?? '');
            if ($file_name !== '' && defined('BLUEBERRY_PLUGIN_DIR')) {
                $prefix = rtrim(BLUEBERRY_PLUGIN_DIR, '/') . '/';
                if (strpos($file_name, $prefix) === 0) {
                    $file_name = substr($file_name, strlen($prefix));
                }
            }
            $files[] = [
                'file' => $file_name,
                'statements' => $statements,
                'covered' => $covered,
                'percent' => $percent,
                'methods' => (int) ($metrics['methods'] ?? 0),
                'covered_methods' => (int) ($metrics['coveredmethods'] ?? 0),
                'branches' => (int) ($metrics['conditionals'] ?? 0),
                'covered_branches' => (int) ($metrics['coveredconditionals'] ?? 0),
            ];
        }

        usort($files, static function ($a, $b) {
            return ($a['percent'] ?? 0) <=> ($b['percent'] ?? 0);
        });

        return [
            'overall' => $overall,
            'files' => $files,
        ];
    }

    private static function text_row(string $label, string $name, string $value, string $placeholder): void
    {
        echo '<tr>';
        echo '<th scope="row"><label for="' . esc_attr($name) . '">' . esc_html($label) . '</label></th>';
        echo '<td><input name="' . esc_attr($name) . '" id="' . esc_attr($name) . '" type="text" class="regular-text" value="' . esc_attr($value) . '" placeholder="' . esc_attr($placeholder) . '" /></td>';
        echo '</tr>';
    }

    private static function password_row(string $label, string $name, string $value): void
    {
        echo '<tr>';
        echo '<th scope="row"><label for="' . esc_attr($name) . '">' . esc_html($label) . '</label></th>';
        echo '<td><input name="' . esc_attr($name) . '" id="' . esc_attr($name) . '" type="password" class="regular-text" value="' . esc_attr($value) . '" /></td>';
        echo '</tr>';
    }
}
