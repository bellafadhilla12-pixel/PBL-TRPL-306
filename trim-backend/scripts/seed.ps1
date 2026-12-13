param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$SeederArgs
)

# Jalankan seeder sebagai trim_admin (DML+DDL), bukan trim_app (least privilege).
# Password dibaca dari storage/security/credentials.local.json (gitignored).

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$credFile = Join-Path $projectRoot 'storage\security\credentials.local.json'

if (-not (Test-Path $credFile)) {
    throw "File kredensial tidak ditemukan: $credFile"
}

$creds = Get-Content $credFile -Raw | ConvertFrom-Json

$env:DB_USERNAME = 'trim_admin'
$env:DB_PASSWORD = $creds.admin

try {
    Push-Location $projectRoot
    & php artisan db:seed @SeederArgs
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:DB_USERNAME, Env:DB_PASSWORD -ErrorAction SilentlyContinue
    Pop-Location
}
