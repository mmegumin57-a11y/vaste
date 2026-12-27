@echo off
chcp 1252 >nul
title Vaste - serveur pour iPhone
if not exist "%~dp0Vaste - iPhone\index.html" (
  echo La version iPhone n'est pas encore fabriquée. Voir LISEZMOI.md, partie iPhone.
  pause
  exit /b 1
)
cd /d "%~dp0Vaste - iPhone"
echo Sur l'iPhone, connecté au même Wi-Fi, ouvre Safari et tape une de ces adresses :
echo.
powershell -NoProfile -Command "Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.*' -or $_.IPAddress -like '10.*' -or $_.IPAddress -like '172.*' } | ForEach-Object { '   http://' + $_.IPAddress + ':8060' }"
echo.
echo Garde cette fenêtre ouverte pendant que tu joues.
python -m http.server 8060
pause
