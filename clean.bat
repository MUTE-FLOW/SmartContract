@echo off
REM Clean Foundry build artifacts

echo ================================================
echo    Cleaning Build Artifacts
echo ================================================
echo.

echo Removing out/...
if exist out rmdir /s /q out

echo Removing cache/...
if exist cache rmdir /s /q cache

echo Removing broadcast/...
if exist broadcast rmdir /s /q broadcast

echo.
echo ================================================
echo    Clean Complete!
echo ================================================
echo.
echo You can now run deploy.bat to redeploy
echo.

pause
