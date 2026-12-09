@echo off
rem Extract kanji used in the translation (for people editing the translation).
rem Drag and drop the folder containing the .txt files onto this batch file.
rem If run without a folder, the folder of this batch file is used.

set "TARGET=%~1"
if "%TARGET%"=="" set "TARGET=%~dp0."

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0extract_kanji.ps1" "%TARGET%"

if errorlevel 1 (
    echo.
    echo *** FAILED ***
) else (
    echo.
    echo kanji_only.txt created.
)
pause