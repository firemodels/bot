@echo off
setlocal
set "grep=%~dp0..\..\Scripts\grep.bat"
if "%~1"=="-h" (
  call :usage
  exit /b 0
)
call "%~dp0..\bundle_lock.bat" acquire || exit /b 1
call :run_bundle %*
set "BUNDLE_BUILD_RESULT=%ERRORLEVEL%"
if defined BUNDLE_LOCK_OWNED call "%~dp0..\bundle_lock.bat" release
exit /b %BUNDLE_BUILD_RESULT%

:run_bundle

set USE_CURRENT=0
set S_HASH=
set S_REVISION=
set S_BRANCH=

::set S_HASH=2f257722a
::set S_REVISION=SMV-6.10.5-249
::set S_BRANCH=size64

set UPLOAD_SMVBUNDLE=
::*** parse command line arguments
call :getopts %*

if "x%STOPSCRIPT%" == "x" goto endif
  set STOPSCRIPT=
  exit /b 1
:endif

if not exist %userprofile%\.bundle mkdir %userprofile%\.bundle

:: define directories used by script

set CURDIR=%CD%

cd %CURDIR%\output
set OUTDIR=%CD%
cd %CURDIR%

cd ..\..\..
set GITROOT=%CD%
cd %CURDIR%

set GAWK=%GITROOT%\bot\scripts\bin\gawk.exe

if x%USE_CURRENT% == x0 goto else_use_current
  cd %GITROOT%\smv
  git describe | %GAWK% "{ sub(/-[^-]+$/, \"\"); print }"            > %OUTDIR%\SMV_REVISION
  git describe | %GAWK% "{ match($0, /-g([^-]+)$/, a); print a[1] }" > %OUTDIR%\SMV_HASH
  set /p smv_hash=<%OUTDIR%\SMV_HASH
  cd %CURDIR%
  goto endif_use_current
:else_use_current
  call get_smv_hash_revisions %S_HASH% %S_REVISION% > %OUTDIR%\stage1_hash 2>&1
  set /p smv_hash=<%OUTDIR%\SMV_HASH

  echo *** cloning smv repo
  call clone_smv_repo %smv_hash%  %S_BRANCH% > %OUTDIR%\stage2_clone 2>&1
:endif_use_current

cd %GITROOT%\smv
git describe --abbrev=7 --long --dirty > %OUTDIR%\smvrepo_revision
set /p smvrepo_revision=<%OUTDIR%\smvrepo_revision
set BUNDLE_SMV_TAG=%smvrepo_revision%
echo ***     smv hash: %smv_hash%
echo *** smv revision: %smvrepo_revision%
echo.

set progs=LIBS pnginfo part2iso fds2fed wind2fds smokeview
for %%x in ( %progs% ) do (
  title Building %%x
  cd %GITROOT%\smv\Build\%%x\intel_win
  echo *** building %%x
  call make_%%x > %OUTDIR%\stage4_%%x 2>&1
) 

echo *** bundling smokeview
Title Building Smokeview bundle

set scan_smv_bundle=1
cd %CURDIR%\..\release
call make_smv_bundle %BUNDLE_SMV_TAG% %scan_smv_bundle%

cd %CURDIR%

set UPLOADDIR=%userprofile%\.bundle\bundles
echo smokeview bundle created: %UPLOADDIR%\%smvrepo_revision%_win.exe

if "x%UPLOAD_SMVBUNDLE%" == "x" goto skip_upload
echo *** uploading Smokeview bundle
Title Building Smokeview bundle

set filelist=%TEMP%\smv_files_win.out
gh release view SMOKEVIEW_TEST  -R github.com/%UPLOADOWNER%/test_bundles | "%grep%" SMV | "%grep%" -v FDS | "%grep%" -v CFAST | "%grep%" win | %GAWK% "{print $2}" > %filelist%
for /F "tokens=*" %%A in (%filelist%) do gh release delete-asset SMOKEVIEW_TEST %%A  -R github.com/%UPLOADOWNER%/test_bundles -y
erase %filelist%

echo uploading %smvrepo_revision%_win.exe to github.com//%UPLOADOWNER%/test_bundles
gh release upload SMOKEVIEW_TEST %UPLOADDIR%\%smvrepo_revision%_win.exe  -R github.com/%UPLOADOWNER%/test_bundles --clobber

echo uploading %smvrepo_revision%_win_manifest.html to github.com//%UPLOADOWNER%/test_bundles
gh release upload SMOKEVIEW_TEST %UPLOADDIR%\%smvrepo_revision%_win_manifest.html  -R github.com/%UPLOADOWNER%/test_bundles --clobber

echo *** upload complete
:skip_upload

goto eof


::-----------------------------------------------------------------------
:usage
::-----------------------------------------------------------------------

:usage
echo.
echo BuildSmvNightly usage
echo.
echo Options:
echo -C - use current smv revision
echo -h - display this message
echo -u - upload bundle to github.com/%username%/test_bundles/releases/tag/SMOKEVIEW_TEST
echo -U - upload bundle to github.com/firemodels/test_bundles/releases/tag/SMOKEVIEW_TEST
exit /b 0

::-----------------------------------------------------------------------
:getopts
::-----------------------------------------------------------------------
 set STOPSCRIPT=
 if (%1)==() exit /b
 set valid=0
 set arg=%1
 
 if "%1" EQU "-h" (
   call :usage
   set STOPSCRIPT=1
   exit /b
 )
 if "%1" EQU "-C" (
   set USE_CURRENT=1
   set valid=1
 )
 if "%1" EQU "-u" (
   set UPLOAD_SMVBUNDLE=1
   set UPLOADOWNER=%username%
   set valid=1
 )
 if "%1" EQU "-U" (
   set UPLOAD_SMVBUNDLE=1
   set UPLOADOWNER=firemodels
   set valid=1
 )
 shift
 if %valid% == 0 (
   echo.
   echo ***Error: the input argument %arg% is invalid
   echo.
   echo Usage:
   call :usage
   set STOPSCRIPT=1
   exit /b 1
 )
if not (%1)==() goto getopts
exit /b 0

:eof
