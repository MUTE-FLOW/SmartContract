@echo off
REM Check deployer balance on Base Sepolia

echo ================================================
echo    Checking Base Sepolia Balance
echo ================================================
echo.

REM Load .env file
for /f "usebackq tokens=1,2 delims==" %%a in (".env") do (
    if not "%%a"=="" if not "%%b"=="" (
        set %%a=%%b
    )
)

REM Check if private key is set
if "%PRIVATE_KEY%"=="" (
    echo Error: PRIVATE_KEY not set in .env
    pause
    exit /b 1
)

REM Derive address from private key
for /f "tokens=*" %%a in ('cast wallet address --private-key %PRIVATE_KEY%') do set ADDRESS=%%a

echo Your Address: %ADDRESS%
echo.

REM Get balance on Base Sepolia
echo Fetching balance on Base Sepolia...
cast balance %ADDRESS% --rpc-url https://sepolia.base.org

echo.
echo Note: You need at least 0.01 ETH to deploy
echo.
echo Get testnet ETH from:
echo   - https://www.alchemy.com/faucets/base-sepolia
echo   - https://docs.base.org/tools/network-faucets
echo.

pause
