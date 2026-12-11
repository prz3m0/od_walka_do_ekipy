@echo off
rem Pobiera najnowsza wersje gry z GitHuba (uruchom przed praca).
cd /d "%~dp0"
git pull
git log --oneline -5
pause
