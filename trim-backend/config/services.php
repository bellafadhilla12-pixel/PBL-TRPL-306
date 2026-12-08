<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    'whatsapp' => [
        // 'fonnte' memakai API Fonnte; 'log' hanya menulis ke log.
        'driver' => env('WA_GATEWAY_DRIVER', 'log'),
        'token' => env('WA_GATEWAY_TOKEN'),
        'base_url' => env('WA_GATEWAY_BASE_URL', 'https://api.fonnte.com'),
        'group_invite_url' => env('WA_GROUP_INVITE_URL'),
        // Basis URL halaman reset sandi yang dibuka dari WhatsApp. Kosong
        // berarti memakai APP_URL. Untuk HP fisik di jaringan lokal, isi
        // dengan IP LAN backend agar tautan dapat dibuka dari ponsel.
        'reset_link_base_url' => env('WA_RESET_LINK_BASE_URL') ?: env('APP_URL'),
        'reset_link_ttl_minutes' => (int) env('WA_RESET_LINK_TTL_MINUTES', 30),
    ],

];
