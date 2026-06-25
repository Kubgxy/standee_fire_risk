@echo off
setlocal enabledelayedexpansion
set "SCRIPT_DIR=%~dp0"

:: Check arguments
if "%~1"=="" (
    echo Usage: export-pdf.bat ^<path-to-html^> [output.pdf] [--compact]
    echo.
    echo Examples:
    echo   export-pdf.bat .\my-deck\index.html
    echo   export-pdf.bat .\presentation.html .\slides.pdf
    echo   export-pdf.bat .\presentation.html --compact
    exit /b 1
)

:: Check Node.js
where node >nul 2>&1
if errorlevel 1 (
    echo Error: Node.js is required but not installed.
    echo Please install Node.js from https://nodejs.org
    exit /b 1
)

set "INPUT_HTML=%~f1"
if not exist "%INPUT_HTML%" (
    echo File not found: !INPUT_HTML!
    exit /b 1
)

:: Get parent dir of HTML
for %%I in ("%INPUT_HTML%") do set "SERVE_DIR=%%~dpI"
for %%I in ("%INPUT_HTML%") do set "HTML_FILENAME=%%~nxI"

:: Output PDF path
set "OUTPUT_PDF="
set "COMPACT=false"
set "VIEWPORT_W=1920"
set "VIEWPORT_H=1080"

:: Parse remaining args
shift
:parse_args
if "%~1"=="" goto done_args
if "%~1"=="--compact" (
    set "COMPACT=true"
    set "VIEWPORT_W=1280"
    set "VIEWPORT_H=720"
) else (
    set "OUTPUT_PDF=%~f1"
)
shift
goto parse_args
:done_args

if "!OUTPUT_PDF!"=="" (
    for %%I in ("%INPUT_HTML%") do set "OUTPUT_PDF=%%~dpnI.pdf"
)

:: Set up temp folder for Playwright
set "TEMP_DIR=%TEMP%\playwright-pdf-export-temp"
if exist "!TEMP_DIR!" rmdir /s /q "!TEMP_DIR!"
mkdir "!TEMP_DIR!"
mkdir "!TEMP_DIR!\screenshots"

echo Setting up Playwright in temp folder...
pushd "!TEMP_DIR!"

:: Write minimal package.json
(
echo {
echo   "name": "slide-export",
echo   "private": true,
echo   "type": "module"
echo }
) > package.json

:: Install Playwright
call npm install playwright --no-audit --no-fund --quiet >nul 2>&1
if errorlevel 1 (
    echo Error: Failed to install Playwright.
    popd
    exit /b 1
)

:: Ensure chromium is installed
call npx playwright install chromium >nul 2>&1
if errorlevel 1 (
    echo Error: Failed to install Chromium browser for Playwright.
    popd
    exit /b 1
)

popd

echo Exporting slides to PDF...
if "!COMPACT!"=="true" (
    echo Using compact mode ^(1280x720^) for smaller file size
)

:: Run node pointing to our script
:: We run it with NODE_PATH pointing to temp_dir/node_modules so node can find playwright
set "NODE_PATH=!TEMP_DIR!\node_modules"
node "!SCRIPT_DIR!export-pdf.mjs" "!SERVE_DIR!" "!HTML_FILENAME!" "!OUTPUT_PDF!" "!TEMP_DIR!\screenshots" "!VIEWPORT_W!" "!VIEWPORT_H!"
if errorlevel 1 (
    echo Error: PDF export failed.
    rmdir /s /q "!TEMP_DIR!"
    exit /b 1
)

:: Cleanup
rmdir /s /q "!TEMP_DIR!"

echo.
echo ========================================
echo PDF exported successfully.
echo Saved to: !OUTPUT_PDF!
echo ========================================
