@echo off
cd /d "%~dp0"

powershell -NoProfile -ExecutionPolicy Bypass -File ..\bin\import_json.ps1 original.txt translation.json original_ja.txt

if errorlevel 1 (
    echo.
    echo *** FAILED ***
    echo Check that original.txt and translation.json exist.
) else (
    echo.
    echo original_ja.txt created.
)
pause