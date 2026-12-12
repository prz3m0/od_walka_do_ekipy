@echo off
rem Pobiera najnowsza wersje gry z GitHuba (uruchom przed praca).
cd /d "%~dp0"
rem Godot sam zmienia export_presets.cfg i project.godot. Odkladamy te zmiany na bok
rem (git stash), zeby pobieranie sie udalo. Nic nie ginie: git stash list.
git stash push -m "przed pobraniem" >nul 2>&1
git pull
if errorlevel 1 (
  echo.
  echo BLAD: pobieranie sie nie udalo. Wyslij zrzut tego okna.
  pause
  exit /b 1
)
git log --oneline -3
echo.
echo Wersja do zbudowania:
findstr /c:"version/name" /c:"version/code" projekt-godot\export_presets.cfg
pause
