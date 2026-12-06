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
        // 'meta' = WhatsApp Cloud API resmi, 'fonnte' = gateway tidak
        // resmi, 'log' = simulasi tanpa pengiriman.
        'driver' => env('WA_GATEWAY_DRIVER', 'log'),
        'token' => env('WA_GATEWAY_TOKEN'),
        'base_url' => env('WA_GATEWAY_BASE_URL', 'https://api.fonnte.com'),
        'group_invite_url' => env('WA_GROUP_INVITE_URL'),

        'meta' => [
            'phone_number_id' => env('WA_META_PHONE_NUMBER_ID'),
            'access_token' => env('WA_META_ACCESS_TOKEN'),
            'api_version' => env('WA_META_API_VERSION', 'v23.0'),
            'otp_template' => env('WA_META_OTP_TEMPLATE', 'otp_verification'),
            'otp_language' => env('WA_META_OTP_LANGUAGE', 'id'),
        ],
    ],

];
