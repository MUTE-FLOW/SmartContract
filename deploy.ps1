# PowerShell script to deploy to Base Sepolia

Write-Host "Loading .env file..." -ForegroundColor Cyan

# Load .env file
if (Test-Path .env) {
    Get-Content .env | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') {
            $key = $matches[1].Trim()
            $value = $matches[2].Trim()
            if ($key -and $value -and -not $key.StartsWith('#')) {
                [Environment]::SetEnvironmentVariable($key, $value, 'Process')
                Write-Host "  ✓ Loaded $key" -ForegroundColor Green
            }
        }
    }
} else {
    Write-Host "ERROR: .env file not found!" -ForegroundColor Red
    exit 1
}

$PRIVATE_KEY = $env:PRIVATE_KEY
$RPC_URL = $env:RPC_URL
$ETHERSCAN_API_KEY = $env:ETHERSCAN_API_KEY

if (-not $PRIVATE_KEY) {
    Write-Host "ERROR: PRIVATE_KEY not found in .env" -ForegroundColor Red
    exit 1
}

if (-not $RPC_URL) {
    Write-Host "ERROR: RPC_URL not found in .env" -ForegroundColor Red
    exit 1
}

Write-Host "`nDeploying to Base Sepolia..." -ForegroundColor Yellow
Write-Host "RPC: $RPC_URL" -ForegroundColor Gray

# Deploy command
$deployCmd = "forge script script/DeployStackSave.s.sol:DeployStackSave --rpc-url `"$RPC_URL`" --private-key $PRIVATE_KEY --broadcast"

if ($ETHERSCAN_API_KEY) {
    $deployCmd += " --verify --etherscan-api-key $ETHERSCAN_API_KEY"
    Write-Host "Verification: Enabled" -ForegroundColor Green
} else {
    Write-Host "Verification: Skipped (no API key)" -ForegroundColor Yellow
}

Write-Host "`nExecuting deployment...`n" -ForegroundColor Cyan

# Execute
Invoke-Expression $deployCmd

Write-Host "`n✅ Deployment complete!" -ForegroundColor Green
