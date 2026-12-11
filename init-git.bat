@echo off
cd /d "%~dp0"
where git >nul 2>nul || (echo Brak gita. Zainstaluj: https://git-scm.com/download/win & pause & exit /b 1)
if exist .git (echo Repozytorium juz istnieje. & pause & exit /b 0)
git init -b main
git config user.email >nul 2>nul || git config user.email "gracz@localhost"
git config user.name >nul 2>nul || git config user.name "Gry Android"
git add -A
git commit -m "Od Walka do Ekipy 0.18: import z ZIP-a"
git log --oneline
pause
