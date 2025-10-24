@echo off
REM Quick test script for StackSave

echo ================================================
echo    Running StackSave Tests
echo ================================================
echo.

forge test -vv

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ================================================
    echo    All Tests Passed!
    echo ================================================
) else (
    echo.
    echo ================================================
    echo    Tests Failed - Check errors above
    echo ================================================
)

echo.
pause
