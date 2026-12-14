@echo off
setlocal DisableDelayedExpansion
set "BOT_GREP_INVERT="
if "%~1"=="-v" (
  set "BOT_GREP_INVERT=1"
  shift
)
if "%~1"=="" goto usage
if not "%~3"=="" goto usage
set "BOT_GREP_PATTERN=%~1"
set "BOT_GREP_FILE=%~2"
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop'; try {" ^
  "  $pattern = [regex]::new($env:BOT_GREP_PATTERN);" ^
  "  $invert = $env:BOT_GREP_INVERT -eq '1';" ^
  "  $file = $env:BOT_GREP_FILE;" ^
  "  $reader = if ($file -and $file -ne '-') { [IO.File]::OpenText($file) } else { [Console]::In };" ^
  "  $matched = $false;" ^
  "  try { while ($null -ne ($line = $reader.ReadLine())) {" ^
  "    if ($pattern.IsMatch($line) -ne $invert) { [Console]::WriteLine($line); $matched = $true }" ^
  "  } } finally { if ($file -and $file -ne '-') { $reader.Dispose() } };" ^
  "  if ($matched) { exit 0 }; exit 1" ^
  "} catch { [Console]::Error.WriteLine('grep: ' + $_.Exception.Message); exit 2 }"
exit /b %ERRORLEVEL%

:usage
>&2 echo Usage: grep.bat [-v] pattern [file]
exit /b 2
