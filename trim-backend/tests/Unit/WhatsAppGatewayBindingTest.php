<?php

namespace Tests\Unit;

use App\Services\WhatsApp\FonnteGateway;
use App\Services\WhatsApp\LogGateway;
use App\Services\WhatsApp\WhatsAppGateway;
use Tests\TestCase;

class WhatsAppGatewayBindingTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        app()->forgetInstance(WhatsAppGateway::class);
    }

    public function test_uses_fonnte_when_token_is_present(): void
    {
        config()->set('services.whatsapp.driver', 'fonnte');
        config()->set('services.whatsapp.token', 'token');

        $this->assertInstanceOf(FonnteGateway::class, app(WhatsAppGateway::class));
    }

    public function test_falls_back_to_log_gateway_without_token(): void
    {
        config()->set('services.whatsapp.driver', 'fonnte');
        config()->set('services.whatsapp.token', null);

        $this->assertInstanceOf(LogGateway::class, app(WhatsAppGateway::class));
    }
}
