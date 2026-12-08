<?php

namespace Tests\Unit;

use App\Services\WhatsApp\FonnteGateway;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FonnteGatewayTest extends TestCase
{
    public function test_sends_message_and_returns_provider_message_id(): void
    {
        Http::fake([
            'api.fonnte.com/send' => Http::response([
                'status' => true,
                'id' => ['98765'],
            ]),
        ]);

        $gateway = new FonnteGateway('https://api.fonnte.com', 'token-rahasia');
        $result = $gateway->send('0812-3456-7890', 'Kode OTP: 123456');

        $this->assertTrue($result->sent);
        $this->assertSame('98765', $result->messageId);
        $this->assertFalse($result->simulated);

        Http::assertSent(function (Request $request): bool {
            return $request->url() === 'https://api.fonnte.com/send'
                && $request['target'] === '081234567890'
                && $request['message'] === 'Kode OTP: 123456'
                && $request->hasHeader('Authorization', 'token-rahasia');
        });
    }

    public function test_reports_number_that_is_not_registered_on_whatsapp(): void
    {
        Http::fake([
            'api.fonnte.com/send' => Http::response([
                'status' => false,
                'reason' => 'Target is not registered on WhatsApp',
            ]),
        ]);

        $result = (new FonnteGateway('https://api.fonnte.com', 'token'))
            ->send('081234567890', 'Halo');

        $this->assertFalse($result->sent);
        $this->assertSame(
            'Target is not registered on WhatsApp',
            $result->error,
        );
    }

    public function test_reports_gateway_http_failure(): void
    {
        Http::fake([
            'api.fonnte.com/send' => Http::response(['message' => 'Unauthorized'], 401),
        ]);

        $result = (new FonnteGateway('https://api.fonnte.com', 'token'))
            ->send('081234567890', 'Halo');

        $this->assertFalse($result->sent);
        $this->assertStringContainsString('HTTP 401', (string) $result->error);
    }
}
