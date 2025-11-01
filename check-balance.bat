@echo off
REM Check deployer balance on Flow Testnet

echo ================================================
echo    Checking Flow Testnet Balance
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

REM Get balance on Flow Testnet
echo Fetching balance on Flow Testnet...
cast balance %ADDRESS% --rpc-url %RPC_URL%

echo.
echo Note: You need at least 0.01 FLOW to deploy
echo.
echo Get testnet FLOW from:
echo   - https://faucet.flow.com
echo.

pause
