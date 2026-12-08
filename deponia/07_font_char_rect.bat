..\bin\font_char_rect.exe .\font.cfg .\rect_list.txt .\ORIG_DATA_UNMASKED

@echo.
@echo Updating rect_list.txt: ORIG_DATA_UNMASKED -^> FONT_MERGED
@powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=(Resolve-Path -LiteralPath 'rect_list.txt').ProviderPath; $e=[Text.Encoding]::GetEncoding(28591); [IO.File]::WriteAllText($p, [IO.File]::ReadAllText($p, $e).Replace('ORIG_DATA_UNMASKED', 'FONT_MERGED'), $e)"
@if errorlevel 1 (echo *** FAILED: rect_list.txt was not updated ***) else (echo rect_list.txt updated.)
pause