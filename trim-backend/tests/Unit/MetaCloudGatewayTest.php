<?php

namespace Tests\Unit;

use App\Services\WhatsApp\MetaCloudGateway;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class MetaCloudGatewayTest extends TestCase
{
    public function test_sends_otp_as_approved_authentication_template(): void
    {
        Http::fake([
            'graph.facebook.com/*' => Http::response([
                'messaging_product' => 'whatsapp',
                'messages' => [['id' => 'wamid.TEST123']],
            ]),
        ]);

        $gateway = new MetaCloudGateway(
            phoneNumberId: '1234567890',
            accessToken: 'token-rahasia',
            apiVersion: 'v23.0',
            otpTemplate: 'otp_verification',
            otpLanguage: 'id',
        );

        $result = $gateway->sendOtp(
            '0812-3456-7890',
            '654321',
            'Kode OTP TRIM: 654321',
        );

        $this->assertTrue($result->sent);
        $this->assertSame('wamid.TEST123', $result->messageId);
        $this->assertFalse($result->simulated);

        Http::assertSent(function (Request $request): bool {
            return $request->url() === 'https://graph.facebook.com/v23.0/1234567890/messages'
                && $request->hasHeader('Authorization', 'Bearer token-rahasia')
                && $request['messaging_product'] === 'whatsapp'
                && $request['to'] === '6281234567890'
                && $request['type'] === 'template'
                && $request['template']['name'] === 'otp_verification'
                && $request['template']['language']['code'] === 'id'
                && $request['template']['components'][0]['parameters'][0]['text'] === '654321';
        });
    }

    public function test_sends_free_form_text_message(): void
    {
        Http::fake([
            'graph.facebook.com/*' => Http::response([
                'messages' => [['id' => 'wamid.TEXT']],
            ]),
        ]);

        $result = (new MetaCloudGateway('123', 'token'))
            ->send('081234567890', 'Halo warga');

        $this->assertTrue($result->sent);
        $this->assertSame('wamid.TEXT', $result->messageId);

        Http::assertSent(function (Request $request): bool {
            return $request['type'] === 'text'
                && $request['to'] === '6281234567890'
                && $request['text']['body'] === 'Halo warga';
        });
    }

    public function test_prefers_friendly_meta_error_message(): void
    {
        Http::fake([
            'graph.facebook.com/*' => Http::response([
                'error' => [
                    'message' => 'Generic provider error',
                    'error_user_msg' => 'Nomor tidak terdaftar di WhatsApp.',
                ],
            ], 400),
        ]);

        $result = (new MetaCloudGateway('123', 'token'))
            ->sendOtp('081234567890', '111111', 'Kode OTP');

        $this->assertFalse($result->sent);
        $this->assertSame('Nomor tidak terdaftar di WhatsApp.', $result->error);
    }

    public function test_reports_generic_meta_error_message(): void
    {
        Http::fake([
            'graph.facebook.com/*' => Http::response([
                'error' => ['message' => 'Invalid OAuth access token.'],
            ], 401),
        ]);

        $result = (new MetaCloudGateway('123', 'token'))
            ->sendOtp('081234567890', '111111', 'Kode OTP');

        $this->assertFalse($result->sent);
        $this->assertSame('Invalid OAuth access token.', $result->error);
    }

    public function test_reports_http_status_when_error_body_is_empty(): void
    {
        Http::fake([
            'graph.facebook.com/*' => Http::response([], 500),
        ]);

        $result = (new MetaCloudGateway('123', 'token'))
            ->sendOtp('081234567890', '111111', 'Kode OTP');

        $this->assertFalse($result->sent);
        $this->assertStringContainsString('HTTP 500', (string) $result->error);
    }
}
