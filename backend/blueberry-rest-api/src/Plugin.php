<?php

declare(strict_types=1);

namespace Blueberry;

use Blueberry\Database\Schema;
use Blueberry\Admin\Dashboard;
use Blueberry\Rest\Routes;
use Blueberry\Support\Mailer;
use Blueberry\Support\MailLogger;

final class Plugin {

	/**
	 * Bootstrap the plugin hooks (DB schema, REST routes, mailer, admin UI).
	 */
	public static function init(): void {

		register_activation_hook( BLUEBERRY_PLUGIN_FILE, array( Schema::class, 'create_tables' ) );

		add_action(
			'admin_enqueue_scripts',
			function () {

				// Your ORIGINAL colored SVG (keep your fills)
				$svg = <<<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="327.71 25.99 266.16 223.37">
  <path fill="#4765AD" d="M422.33,156.99c0-38.78,24.44-71.88,58.69-84.93c-12.95-27.21-40.6-46.07-72.72-46.07  c-44.51,0-80.59,36.08-80.59,80.59c0,44.51,36.08,80.58,80.59,80.58c6.36,0,12.53-0.81,18.47-2.21  C423.92,176.14,422.33,166.75,422.33,156.99z"/>
  <path fill="#4765AD" d="M593.87,156.99c0,44.5-36.08,80.58-80.58,80.58c-44.5,0-80.58-36.08-80.58-80.58  c0-44.51,36.08-80.58,80.58-80.58C557.79,76.41,593.87,112.49,593.87,156.99z"/>
  <path fill="#28397B" d="M538.84,156.99c-0.72,0-1.44-0.17-2.09-0.51l-11.39-6l-11.38,6c-1.51,0.78-3.34,0.65-4.71-0.35  c-1.38-1-2.08-2.69-1.79-4.38l2.17-12.69l-9.21-8.98c-1.22-1.2-1.65-2.97-1.14-4.59c0.53-1.61,1.93-2.8,3.61-3.05l12.74-1.84  l5.69-11.54c0.76-1.53,2.31-2.49,4.01-2.49c1.71,0,3.26,0.96,4.01,2.49l5.7,11.54l12.74,1.84c1.68,0.25,3.08,1.44,3.61,3.05  c0.53,1.63,0.09,3.4-1.13,4.59l-9.22,8.98l2.18,12.69c0.29,1.68-0.39,3.38-1.78,4.38C540.69,156.71,539.77,156.99,538.84,156.99z"/>
  <path fill="#28397B" d="M381.68,126.83c-0.72,0-1.44-0.18-2.09-0.51l-11.38-5.99l-11.39,5.99c-1.5,0.79-3.33,0.66-4.71-0.34  c-1.38-1-2.08-2.7-1.78-4.38l2.17-12.68l-9.22-8.98c-1.22-1.19-1.66-2.97-1.13-4.59c0.52-1.61,1.93-2.8,3.6-3.04l12.75-1.85  l5.69-11.53c0.76-1.53,2.31-2.5,4.02-2.5c1.7,0,3.25,0.96,4.01,2.5l5.7,11.53l12.73,1.85c1.68,0.24,3.1,1.43,3.61,3.04  c0.53,1.63,0.09,3.4-1.12,4.59l-9.23,8.98l2.18,12.68c0.3,1.68-0.39,3.38-1.77,4.38C383.52,126.53,382.6,126.83,381.68,126.83z"/>
  <path fill="#B5CE61" d="M383.9,249.05c13.36,0.31,26.79-4.6,36.96-14.79c10.2-10.18,15.09-23.62,14.79-36.96  c-13.34-0.31-26.79,4.58-36.96,14.78C388.5,222.27,383.6,235.7,383.9,249.05z"/>
  <path fill="#B5CE61" d="M467.32,249.06c0.19-8.16-2.8-16.39-9.03-22.6c-6.23-6.23-14.44-9.23-22.61-9.04  c-0.19,8.16,2.81,16.37,9.04,22.6C450.94,246.25,459.17,249.24,467.32,249.06z"/>
</svg>
SVG;

				$svg     = preg_replace( '/\s+/', ' ', trim( $svg ) );
				$dataUri = 'data:image/svg+xml;base64,' . base64_encode( $svg );

				// Inject JS that replaces WP's svg-background with our own <img>
				$js = 'document.addEventListener("DOMContentLoaded", function () {
        var li = document.querySelector("#adminmenu li.toplevel_page_blueberry-dashboard");
        if (!li) return;
        var wrap = li.querySelector(".wp-menu-image");
        if (!wrap) return;

        // Remove WP "svg background" styling + class
        wrap.classList.remove("svg");
        wrap.style.backgroundImage = "none";
        wrap.style.background = "none";

        // Insert our own IMG (full-color, not rewritten)
            wrap.innerHTML = \'<img src="' . esc_js( $dataUri ) . '" alt="" aria-hidden="true" />\';
        });';

				wp_add_inline_script( 'jquery-core', $js ); // jquery-core is always present in admin
			}
		);

		add_action(
			'admin_head',
			function () {
				echo '<style>
      #adminmenu li.toplevel_page_blueberry-dashboard .wp-menu-image img{
        width:21px;height:21px;
        padding:6px 0;
        display:block;
        margin:0 auto;
      }
        </style>';
			}
		);

		add_action( 'rest_api_init', array( Routes::class, 'register' ) );
		add_action( 'phpmailer_init', array( Mailer::class, 'configure' ) );
		add_action( 'wp_mail_failed', array( MailLogger::class, 'logFailure' ) );
		add_action( 'admin_menu', array( Dashboard::class, 'register' ) );
		add_action( 'wp_ajax_blueberry_run_phpunit', array( Dashboard::class, 'run_phpunit' ) );
	}
}
