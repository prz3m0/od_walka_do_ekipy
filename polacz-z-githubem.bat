@echo off
rem Jednorazowo: podpina ten folder pod GitHuba i przechodzi na historie z GitHuba.
rem Pliki gry sa te same; lokalne niezapisane zmiany w plikach z repo zostana zastapione.
cd /d "%~dp0"
git remote get-url origin >nul 2>nul || git remote add origin https://github.com/prz3m0/od_walka_do_ekipy.git
git fetch origin
git reset --hard origin/main
git branch -u origin/main
git log --oneline -5
pause
