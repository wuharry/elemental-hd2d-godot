@echo off
setlocal
set "ENGINE=%GODOT_BIN%"
if not defined ENGINE set "ENGINE=E:\06_Apps\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot"
"%ENGINE%" --path "%~dp0..\.." --resolution 1000x900 --script res://tools/tide_mage/atelier.gd
if errorlevel 1 pause
