@echo off
setlocal
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
  echo Virtual environment missing. Create it with: py -3.11 -m venv .venv
  echo Then install dependencies with: .venv\Scripts\python -m pip install -r requirements.txt
  pause
  exit /b 1
)
set PYTHONPATH=src
".venv\Scripts\python.exe" -m jamal --config config\config.yaml --dry-run
pause
