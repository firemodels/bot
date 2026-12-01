@echo off
setlocal DisableDelayedExpansion

if "%~1"=="" goto usage
if not "%~2"=="" goto usage
if /I not "%~x1"==".html" goto usage

where pandoc.exe >nul 2>&1
if errorlevel 1 (
  echo Pandoc is required. Install it from https://pandoc.org/installing.html. 1>&2
  exit /b 1
)

if not exist "%~f1" (
  echo Input file not found: "%~1" 1>&2
  exit /b 1
)

pandoc.exe --from=html --to=gfm --wrap=none --eol=crlf --output="%~dpn1.md" < "%~f1"
exit /b %errorlevel%

:usage
echo Usage: %~nx0 INPUT.html 1>&2
exit /b 2
