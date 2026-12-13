param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$MigrateArgs
)

# Jalankan migrasi sebagai trim_admin (butuh DDL), bukan trim_app.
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
    & php artisan migrate @MigrateArgs
    exit $LASTEXITCODE
}
finally {
    Remove-Item Env:DB_USERNAME, Env:DB_PASSWORD -ErrorAction SilentlyContinue
    Pop-Location
}
