@echo off
setlocal
pushd "%~dp0" || exit /b 1
if exist "Runtime\python\python.exe" goto embedded
where py.exe >nul 2>nul
if not errorlevel 1 goto launcher
where python.exe >nul 2>nul
if not errorlevel 1 goto python
echo Python 3.9+ is required for the source edition. See README.md.
set "result=1"
goto finish
:embedded
"Runtime\python\python.exe" -X utf8 start.py %*
goto done
:launcher
py -3 -X utf8 start.py %*
goto done
:python
python -X utf8 start.py %*
:done
set "result=%errorlevel%"
:finish
popd
if not "%result%"=="0" if "%~1"=="" pause
exit /b %result%
