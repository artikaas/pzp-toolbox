<?php
/**
 * Applicatieconfiguratie: registreert de projectmodule 'site'
 * (setupcommando, Twig-functie vite(), afhandeling contactformulier).
 *
 * Mail: staat SMTP_HOST in .env, dan verstuurt Craft via die SMTP-server (bijvoorbeeld op een Hetzner
 * Cloud-server, waar poort 25 en 465 dicht zitten: gebruik 587). Zonder SMTP_HOST gelden de instellingen
 * uit het CP (lokaal: Mailpit van ddev; Hetzner Webhosting: sendmail).
 */

use craft\helpers\App;

$config = [
    'id' => App::env('CRAFT_APP_ID') ?: 'site',
    'modules' => [
        'site' => \modules\site\Module::class,
    ],
    'bootstrap' => ['site'],
];

if (App::env('SMTP_HOST')) {
    $config['components']['mailer'] = function() {
        $settings = App::mailSettings();
        $settings->transportType = \craft\mail\transportadapters\Smtp::class;
        $settings->transportSettings = [
            'host' => App::env('SMTP_HOST'),
            'port' => App::env('SMTP_PORT') ?: '587',
            'useAuthentication' => (bool)App::env('SMTP_USERNAME'),
            'username' => App::env('SMTP_USERNAME') ?: '',
            'password' => App::env('SMTP_PASSWORD') ?: '',
        ];
        if (App::env('SYSTEM_EMAIL')) {
            $settings->fromEmail = App::env('SYSTEM_EMAIL');
        }
        return Craft::createObject(App::mailerConfig($settings));
    };
}

return $config;
