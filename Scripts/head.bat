@echo off
setlocal DisableDelayedExpansion
set "BOT_LINE_COUNT=10"
if "%~1"=="-n" goto count_option
set "BOT_LINE_FIRST=%~1"
if "%BOT_LINE_FIRST%"=="-" goto input
if not "%BOT_LINE_FIRST:~0,1%"=="-" goto input
set "BOT_LINE_COUNT=%BOT_LINE_FIRST:~1%"
shift
goto input

:count_option
if "%~2"=="" goto usage
set "BOT_LINE_COUNT=%~2"
shift
shift

:input
if not "%~2"=="" goto usage
set "BOT_LINE_FILE=%~1"
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop'; try {" ^
  "  $count = 10;" ^
  "  if ($env:BOT_LINE_COUNT -and ($env:BOT_LINE_COUNT -cnotmatch '^\d+$' -or -not [int]::TryParse($env:BOT_LINE_COUNT, [ref]$count))) { throw 'invalid line count' };" ^
  "  $file = $env:BOT_LINE_FILE;" ^
  "  $reader = if ($file -and $file -ne '-') { [IO.File]::OpenText($file) } else { [Console]::In };" ^
  "  try { for ($i = 0; $i -lt $count -and $null -ne ($line = $reader.ReadLine()); $i++) { [Console]::WriteLine($line) } }" ^
  "  finally { if ($file -and $file -ne '-') { $reader.Dispose() } };" ^
  "} catch { [Console]::Error.WriteLine('head: ' + $_.Exception.Message); exit 1 }"
exit /b %ERRORLEVEL%

:usage
>&2 echo Usage: head.bat [-COUNT ^| -n COUNT] [file]
exit /b 1
