@echo off
cd /d "%~dp0"
git apply --ignore-whitespace --whitespace=nowarn fix.patch
if errorlevel 1 (
  echo Nothing was changed. Send the error above to Claude.
  exit /b 1
)
echo Applied. Open Godot and test the game.
