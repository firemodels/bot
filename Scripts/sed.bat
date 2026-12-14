@echo off
setlocal DisableDelayedExpansion
set "BOT_SED_QUIET="
set "BOT_SED_BACKUP="
if "%~1"=="-n" (
  set "BOT_SED_QUIET=1"
  shift
)
if "%~1"=="-i.bak" (
  set "BOT_SED_BACKUP=1"
  shift
)
if "%~1"=="" goto usage
if not "%~3"=="" goto usage
if defined BOT_SED_BACKUP if "%~2"=="" goto usage
set "BOT_SED_EXPRESSION=%~1"
set "BOT_SED_FILE=%~2"
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
  "$ErrorActionPreference = 'Stop'; $temp = $null; $reader = $null; $writer = $null; try {" ^
  "  $commands = foreach ($entry in ($env:BOT_SED_EXPRESSION -split ';')) {" ^
  "    $command = $entry.Trim();" ^
  "    if ($command -cmatch '^/((?:\\.|[^/])+)/,\$\s*([dp])$') {" ^
  "      [pscustomobject]@{ Action = $Matches[2]; Pattern = [regex]::new($Matches[1].Replace('\/', '/')); InRange = $false }" ^
  "    } elseif ($command -cmatch '^s/((?:\\.|[^/])*)/((?:\\.|[^/])*)/(g?)$') {" ^
  "      [pscustomobject]@{ Action = 's'; Pattern = [regex]::new($Matches[1].Replace('\/', '/')); Replacement = $Matches[2].Replace('\/', '/'); Count = if ($Matches[3] -eq 'g') { -1 } else { 1 } }" ^
  "    } else { throw ('Unsupported expression: ' + $command) }" ^
  "  };" ^
  "  $file = $env:BOT_SED_FILE; $inPlace = $env:BOT_SED_BACKUP -eq '1';" ^
  "  if ($inPlace) {" ^
  "    if (!$file -or $file -eq '-') { throw 'In-place editing requires a file.' };" ^
  "    $file = [IO.Path]::GetFullPath($file);" ^
  "    $temp = [IO.Path]::Combine([IO.Path]::GetDirectoryName($file), [IO.Path]::GetRandomFileName());" ^
  "    $writer = [IO.StreamWriter]::new($temp);" ^
  "  } else { $writer = [Console]::Out };" ^
  "  $reader = if ($file -and $file -ne '-') { [IO.File]::OpenText($file) } else { [Console]::In };" ^
  "  :inputLines while ($null -ne ($line = $reader.ReadLine())) {" ^
  "    foreach ($command in $commands) {" ^
  "      if ($command.Action -eq 's') { $line = $command.Pattern.Replace($line, $command.Replacement, $command.Count); continue };" ^
  "      $command.InRange = $command.InRange -or $command.Pattern.IsMatch($line);" ^
  "      if ($command.InRange) { if ($command.Action -eq 'd') { continue inputLines }; $writer.WriteLine($line) }" ^
  "    };" ^
  "    if ($env:BOT_SED_QUIET -ne '1') { $writer.WriteLine($line) }" ^
  "  };" ^
  "  if ($inPlace) { $reader.Dispose(); $writer.Dispose(); [IO.File]::Replace($temp, $file, ($file + '.bak')); $temp = $null }" ^
  "} catch { [Console]::Error.WriteLine('sed: ' + $_.Exception.Message); exit 2 } finally {" ^
  "  if ($reader -and $reader -ne [Console]::In) { $reader.Dispose() };" ^
  "  if ($writer -and $writer -ne [Console]::Out) { $writer.Dispose() };" ^
  "  if ($temp -and [IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }"
exit /b %ERRORLEVEL%

:usage
>&2 echo Usage: sed.bat [-n] [-i.bak] expression [file]
exit /b 2
