@echo off
rem Lance la version de travail du jeu (dossier game) avec Godot 4.8.
rem Si Godot est ailleurs : définis la variable GODOT_JEU, ou mets Godot dans le dossier « outils ».
setlocal
set "G=%GODOT_JEU%"
if not defined G for %%d in ("%~dp0outils" "%USERPROFILE%\Downloads\GODOT\Godot_v4.8-stable_win64.exe" "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe" "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64" "%USERPROFILE%\Downloads" "%USERPROFILE%\Desktop" "%USERPROFILE%\Godot" "C:\Godot") do if not defined G if exist "%%~d\Godot_v4.8-stable_win64.exe" if not exist "%%~d\Godot_v4.8-stable_win64.exe\" set "G=%%~d\Godot_v4.8-stable_win64.exe"
if not defined G (
	echo Godot 4.8 est introuvable. Telecharge-le sur godotengine.org et mets-le dans le dossier "outils".
	pause
	exit /b 1
)
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" (
	echo Premiere ouverture : le jeu se prepare. Compte plusieurs minutes, une seule fois.
	start "" /wait "%G%" --headless --path "%~dp0game" --import
	start "" /wait "%G%" --headless --path "%~dp0game" --import
)
start "" "%G%" --path "%~dp0game" %*
