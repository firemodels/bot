@echo off
setlocal EnableExtensions
set "sed=%~dp0..\..\Scripts\sed.bat"

set CDIR=%CD%
set bindir=..\..\Scripts\bin
cd %bindir%
set bindir=%CD%
cd %CDIR%

:: ---- Input handling ----
if "%~1"=="" (
    echo Usage: %~nx0 inputfile
    exit /b 1
)

set "INPUT=%~1"
set "SUMMARYFILE=%CDIR%\output\summary_%RANDOM%.txt"

set "TITLE=%~n1"
set "OUTPUT=%~dpn1_manifest.html"

:: ---- extract summary portion of input file' ----
"%sed%" -n "/SCAN SUMMARY/,$ p" "%INPUT%" | "%sed%" "s/,,/ /g" > "%SUMMARYFILE%"

:: ---- HTML header ----
(
echo ^<html^>^<head^>^<title^>%TITLE% Manifest^</title^>^</head^>
echo ^<body^>
echo ^<h1^>%TITLE% Manifest^</h1^>
) > "%OUTPUT%"

:: ---- summary section ----
echo ^<pre^>       >> %OUTPUT%
type %SUMMARYFILE% >> %OUTPUT%
echo ^</pre^>      >> %OUTPUT%"

:: ---- beginning of table ----
(
echo ^<table border=on^>
echo ^<tr^>^<th^>file^</th^>^<th^>SHA256 hash ^(certutil -hashfile file SHA256^)^</th^>^<th^>virus check^</th^>^</tr^>
) >> "%OUTPUT%"

:: body of table
call "%sed%" "/SCAN SUMMARY/,$ d; s/^[^\\]*\\//; s/,/<\/td><td>/g; s/^/<tr><td>/; s/$/<\/td><\/tr>/" "%INPUT%" >> "%OUTPUT%"

:: ---- end of table ----
(
echo ^</table^>
) >> "%OUTPUT%"


:: ---- HTML footer ----
(
echo ^</pre^>
echo ^</body^>
echo ^</html^>
) >> "%OUTPUT%"

:: ---- Cleanup ----
del "%SUMMARYFILE%" >nul 2>&1

echo Manifest created: %OUTPUT%
endlocal
