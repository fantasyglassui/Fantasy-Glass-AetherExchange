@echo off
rem Starts the AetherExchange Discord lookup bot. Leave this window open; closing it stops the bot.
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (echo Run setup-bot.cmd first.& pause & exit /b 1)
".venv\Scripts\python.exe" -B start-bot.py
echo.
echo The bot has stopped.
pause
