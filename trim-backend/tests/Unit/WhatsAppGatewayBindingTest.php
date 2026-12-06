<?php

namespace Tests\Unit;

use App\Services\WhatsApp\FonnteGateway;
use App\Services\WhatsApp\LogGateway;
use App\Services\WhatsApp\MetaCloudGateway;
use App\Services\WhatsApp\WhatsAppGateway;
use Tests\TestCase;

class WhatsAppGatewayBindingTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        app()->forgetInstance(WhatsAppGateway::class);
    }

    public function test_uses_meta_cloud_api_when_credentials_are_present(): void
    {
        config()->set('services.whatsapp.driver', 'meta');
        config()->set('services.whatsapp.meta.access_token', 'token');
        config()->set('services.whatsapp.meta.phone_number_id', '123');

        $this->assertInstanceOf(MetaCloudGateway::class, app(WhatsAppGateway::class));
    }

    public function test_uses_fonnte_when_token_is_present(): void
    {
        config()->set('services.whatsapp.driver', 'fonnte');
        config()->set('services.whatsapp.token', 'token');

        $this->assertInstanceOf(FonnteGateway::class, app(WhatsAppGateway::class));
    }

    public function test_falls_back_to_log_gateway_without_credentials(): void
    {
        config()->set('services.whatsapp.driver', 'meta');
        config()->set('services.whatsapp.meta.access_token', null);
        config()->set('services.whatsapp.meta.phone_number_id', null);

        $this->assertInstanceOf(LogGateway::class, app(WhatsAppGateway::class));
    }
}
