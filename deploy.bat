@echo off
REM Windows batch script for deployment

echo Loading .env file...
for /f "usebackq tokens=1,2 delims==" %%a in (".env") do (
    if not "%%a"=="" if not "%%b"=="" (
        set %%a=%%b
    )
)

echo.
echo Deploying to Base Sepolia...
forge script script/DeployStackSave.s.sol:DeployStackSave --rpc-url %RPC_URL% --broadcast --verify --etherscan-api-key %ETHERSCAN_API_KEY% -vvvv

pause
