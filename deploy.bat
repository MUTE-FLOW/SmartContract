@echo off
setlocal enabledelayedexpansion
REM Windows batch script for deployment

echo ================================================
echo    StackSave Smart Contract Deployment
echo ================================================
echo.

REM Load .env file
echo Loading .env file...
for /f "usebackq tokens=1,* delims==" %%a in (".env") do (
    set "%%a=%%b"
)

REM Check if private key is set
if "%PRIVATE_KEY%"=="" (
    echo Error: PRIVATE_KEY not set in .env
    pause
    exit /b 1
)

REM Check if RPC URL is set
if "%RPC_URL%"=="" (
    echo Error: RPC_URL not set in .env
    pause
    exit /b 1
)

echo.
echo Deployment Configuration:
echo    Network: Flow EVM Testnet
echo    RPC URL: %RPC_URL%
echo    Deploy Mode: %DEPLOY_MODE%
echo    Use Mocks: %USE_MOCKS%
echo.

echo Deploying StackSaveV3 to Flow EVM Testnet...
echo.

echo Running deployment command...
call "%USERPROFILE%\.foundry\bin\forge.exe" script script/DeployStackSaveV3.s.sol --private-key "%PRIVATE_KEY%" --broadcast --rpc-url "%RPC_URL%" --slow -vvvv

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ================================================
    echo    Deployment Successful!
    echo ================================================
    echo.
    echo Please save the contract addresses above to:
    echo    - backend/.env
    echo    - stacksave-mobile/.env
    echo.
) else (
    echo.
    echo Deployment failed. Check the error messages above.
    echo.
)

pause
