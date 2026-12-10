@echo off
setlocal
pushd "%~dp0" || exit /b 1

call compile.bat
if errorlevel 1 (
    popd
    exit /b 1
)

java -cp "lib\jason-3.3.3.jar;build" jason.infra.local.RunLocalMAS robocup.mas2j
set "RESULT=%ERRORLEVEL%"

popd
exit /b %RESULT%
