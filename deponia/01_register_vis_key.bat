@echo off
cd /d "%~dp0"

powershell -NoProfile -ExecutionPolicy Bypass -File ..\bin\register_vis_key.ps1 data.vis

if errorlevel 1 (
    echo.
    echo *** FAILED ***
    echo Check that VIS3Ext.exe and vis_key.txt are in the bin folder,
    echo and data.vis is in this folder.
) else (
    echo.
    echo VIS KEY is ready.
)
pause