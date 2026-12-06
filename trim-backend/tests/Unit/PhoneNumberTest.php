<?php

namespace Tests\Unit;

use App\Support\PhoneNumber;
use PHPUnit\Framework\TestCase;

class PhoneNumberTest extends TestCase
{
    public function test_normalizes_local_and_international_numbers(): void
    {
        $this->assertSame('081234567890', PhoneNumber::normalize('0812-3456-7890'));
        $this->assertSame('081234567890', PhoneNumber::normalize('+62 812 3456 7890'));
        $this->assertSame('081234567890', PhoneNumber::normalize('6281234567890'));
        $this->assertSame('081234567890', PhoneNumber::normalize('81234567890'));
    }

    public function test_keeps_username_that_is_not_a_phone_number(): void
    {
        $this->assertSame('pengurus', PhoneNumber::normalize('pengurus'));
        $this->assertFalse(PhoneNumber::isPhoneLike('pengurus'));
    }

    public function test_validates_indonesian_mobile_numbers(): void
    {
        $this->assertTrue(PhoneNumber::isValidMobile('081234567890'));
        $this->assertTrue(PhoneNumber::isValidMobile('+62 812 3456 7890'));
        $this->assertFalse(PhoneNumber::isValidMobile('0212345678'));
        $this->assertFalse(PhoneNumber::isValidMobile('0812'));
        $this->assertFalse(PhoneNumber::isValidMobile('pengurus'));
    }

    public function test_masks_number_for_audit_logs(): void
    {
        $this->assertSame('0812****7890', PhoneNumber::mask('081234567890'));
        $this->assertSame('***', PhoneNumber::mask('abc'));
    }

    public function test_converts_numbers_to_international_format_for_official_api(): void
    {
        $this->assertSame('6281234567890', PhoneNumber::toInternational('0812-3456-7890'));
        $this->assertSame('6281234567890', PhoneNumber::toInternational('+62 812 3456 7890'));
        $this->assertSame('6281234567890', PhoneNumber::toInternational('6281234567890'));
        $this->assertSame('6281234567890', PhoneNumber::toInternational('81234567890'));
    }
}
