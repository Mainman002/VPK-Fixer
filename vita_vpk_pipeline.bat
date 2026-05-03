@echo off
setlocal enabledelayedexpansion

:: Arguments
set "VPK_PATH=%~1"
set "BUILDS_DIR=%~2"
set "TEMP_DIR=%BUILDS_DIR%\vpk_temp"

echo Processing VPK: %VPK_PATH%

:: 1. Setup Directories
if not exist "%BUILDS_DIR%" mkdir "%BUILDS_DIR%"
if exist "%TEMP_DIR%" rd /s /q "%TEMP_DIR%"
mkdir "%TEMP_DIR%"

:: 2. Extract VPK (using PowerShell)
powershell -command "Expand-Archive -Path '%VPK_PATH%' -DestinationPath '%TEMP_DIR%'"

:: 3. Run ImageMagick on specific Vita assets
:: Assuming 'magick' is in the System PATH
magick "%TEMP_DIR%\sce_sys\icon0.png" -colors 256 -type palette PNG8:"%TEMP_DIR%\sce_sys\icon0.png"
magick "%TEMP_DIR%\sce_sys\pic0.png" -colors 256 -type palette PNG8:"%TEMP_DIR%\sce_sys\pic0.png"
if exist "%TEMP_DIR%\sce_sys\livearea\contents\bg.png" (
    magick "%TEMP_DIR%\sce_sys\livearea\contents\bg.png" -colors 256 -type palette PNG8:"%TEMP_DIR%\sce_sys\livearea\contents\bg.png"
)

:: 4. Repackage VPK
del "%VPK_PATH%"
powershell -command "Compress-Archive -Path '%TEMP_DIR%\*' -DestinationPath '%VPK_PATH%'"

:: 5. Cleanup
rd /s /q "%TEMP_DIR%"
echo ✔ Windows VPK Fix Complete.
exit /b 0