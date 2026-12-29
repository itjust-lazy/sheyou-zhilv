@echo off
cd /d "%~dp0"
if not exist ".godot\imported\hero.png-*.ctex" ".engine\Godot_v4.4.1-stable_win64.exe" --headless --import --path .
start "" ".engine\Godot_v4.4.1-stable_win64.exe" --path .
