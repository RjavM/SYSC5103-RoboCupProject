@echo off
setlocal
pushd "%~dp0" || exit /b 1

set "JASON_JAR=lib\jason-3.3.3.jar"

if not exist "%JASON_JAR%" (
    echo Jason JAR not found. See README.md.
    popd
    exit /b 1
)

if not exist build mkdir build

javac -cp "%JASON_JAR%" -d build *.java
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" echo Compilation successful.

popd
exit /b %RESULT%
