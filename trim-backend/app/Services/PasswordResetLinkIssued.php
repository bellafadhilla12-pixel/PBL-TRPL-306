<?php

namespace App\Services;

final readonly class PasswordResetLinkIssued
{
    public function __construct(
        public int $idToken,
        public string $token,
    ) {}
}
