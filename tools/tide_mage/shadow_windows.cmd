@echo off
setlocal
set "ENGINE=%GODOT_BIN%"
if not defined ENGINE set "ENGINE=E:\06_Apps\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot"
"%ENGINE%" --path "%~dp0..\.." --screen 0 --script res://tools/tide_mage/wizard_game.gd -- --dev --physical --scene=forest
if errorlevel 1 pause
