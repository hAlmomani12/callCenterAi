@echo off
setlocal
title Manaseer Voice Bot
cd /d "%~dp0"
set "PATH=%USERPROFILE%\.local\bin;%PATH%"
set SETUPTOOLS_SCM_PRETEND_VERSION=1.0.0

if not exist "%~dp0pipecat-main\.venv" (
  echo First time? Run 1-install.bat first.
  pause
  exit /b 1
)

rem --- close any old bot that is still running on port 7860 ---
for /f "tokens=5" %%p in ('netstat -ano ^| findstr ":7860" ^| findstr "LISTENING"') do (
  echo Closing old bot window ^(PID %%p^)...
  taskkill /PID %%p /F >nul 2>&1
)

rem --- copy the latest app files into the engine ---
copy /Y "%~dp0app\manaseer-bot.py" "%~dp0pipecat-main\examples\realtime\manaseer-bot.py" >nul
copy /Y "%~dp0app\ui.html" "%~dp0pipecat-main\examples\realtime\ui.html" >nul
copy /Y "%~dp0knowledge_base.md" "%~dp0pipecat-main\examples\realtime\knowledge_base.md" >nul

cd /d "%~dp0pipecat-main"
if exist ".env" goto have_key
:ask_key
echo.
set "KEY="
set /p "KEY=Paste your Google Gemini key (AQ... / AIza...) or OpenAI key (sk-...) and press Enter: "
if not defined KEY (
  echo No key entered. Try again.
  goto ask_key
)
if /i "%KEY:~0,3%"=="sk-" (
  >".env" echo OPENAI_API_KEY=%KEY%
) else (
  >".env" echo GOOGLE_API_KEY=%KEY%
)
:have_key

rem --- Gemini needs the Google library (installed once, the first time) ---
findstr /b /c:"GOOGLE_API_KEY=" ".env" >nul 2>&1 && (
  uv run python -c "import google.genai" >nul 2>&1 || (
    echo Installing the Google Gemini library ^(first time only^)...
    uv sync --extra openai --extra google --extra webrtc --extra runner --extra silero --extra websocket --extra daily --extra livekit
  )
)

echo.
echo Choose a voice (auto-selects 1 in 5 seconds):
echo   1. male, natural      ^(OpenAI cedar / Gemini Charon^)
echo   2. female, natural    ^(OpenAI marin / Gemini Kore^)
echo   3. male, deeper       ^(OpenAI ash   / Gemini Orus^)
echo   4. female, cheerful   ^(OpenAI coral / Gemini Aoede^)
choice /c 1234 /n /t 5 /d 1 /m "Press 1-4: "
set "BOT_VOICE=cedar"
if errorlevel 2 set "BOT_VOICE=marin"
if errorlevel 3 set "BOT_VOICE=ash"
if errorlevel 4 set "BOT_VOICE=coral"
echo Voice: %BOT_VOICE%

echo.
echo Starting... the browser will open by itself as soon as the bot is ready.
echo Keep this window open during the call. Close it to stop the bot.
echo.
rem Open the browser as soon as the bot answers (up to 3 minutes on the first run).
start "" /min powershell -NoProfile -WindowStyle Hidden -Command "for($i=0;$i -lt 180;$i++){try{Invoke-WebRequest 'http://localhost:7860/healthz' -UseBasicParsing -TimeoutSec 2 | Out-Null; Start-Process 'http://localhost:7860/client/?v=%RANDOM%%RANDOM%'; break}catch{Start-Sleep 1}}"
uv run python examples\realtime\manaseer-bot.py
echo.
echo The bot stopped. If you see an error above, take a screenshot.
pause
