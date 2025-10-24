@echo off
REM Windows batch script for deployment

echo ================================================
echo    StackSave Smart Contract Deployment
echo ================================================
echo.

REM Load .env file
echo Loading .env file...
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

REM Check if RPC URL is set
if "%RPC_URL%"=="" (
    echo Error: RPC_URL not set in .env
    pause
    exit /b 1
)

echo.
echo Deployment Configuration:
echo    Network: Base Sepolia
echo    RPC URL: %RPC_URL%
echo    Deploy Mode: %DEPLOY_MODE%
echo    Use Mocks: %USE_MOCKS%
echo.

echo Deploying StackSaveV3 to Base Sepolia...
echo.

forge script script/DeployStackSaveV3.s.sol:DeployStackSaveV3 --rpc-url %RPC_URL% --private-key %PRIVATE_KEY% --broadcast --verify --etherscan-api-key %ETHERSCAN_API_KEY% -vvvv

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
