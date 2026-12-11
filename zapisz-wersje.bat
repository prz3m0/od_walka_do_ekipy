@echo off
cd /d "%~dp0"
set /p MSG=Opis zmian (Enter = "Nowa wersja"): 
if "%MSG%"=="" set MSG=Nowa wersja
git add -A
git commit -m "%MSG%"
git pull --no-edit
git push
git log --oneline -5
pause
