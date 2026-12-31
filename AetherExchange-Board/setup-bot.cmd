@echo off
rem One-time setup for the AetherExchange Discord lookup bot on Windows.
rem Creates a private Python environment in this folder, installs discord.py and opens the settings file.
cd /d "%~dp0"
set "PY=python"
where py >nul 2>nul && set "PY=py -3"
%PY% --version >nul 2>nul || (echo Python 3.11 or newer is needed. Install it from python.org, tick "Add python.exe to PATH", then run this again.& pause & exit /b 1)
if not exist ".venv\Scripts\python.exe" %PY% -m venv .venv || (echo Could not create the Python environment.& pause & exit /b 1)
".venv\Scripts\python.exe" -m pip install --disable-pip-version-check -r requirements-bot.txt || (echo Could not install discord.py. Check your internet connection and run this again.& pause & exit /b 1)
if not exist ".env" copy ".env.example" ".env" >nul
echo.
echo Setup finished. Notepad will open the settings file.
echo Paste your bot token after AEX_BOT_TOKEN= , save, close Notepad, then run start-bot.cmd.
start "" notepad ".env"
pause
