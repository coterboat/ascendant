@echo off
rem Double-click in Explorer to open the Review Table (accept or reject generated concept art, 3D models, voices,
rem pictures and films) in your browser. Keep this window open while you review; close it to stop the table.
rem The Windows twin of scripts/review.sh. An optional first argument is the port (default 8766).
rem Written with no labels and no goto: this repo stores text files with LF line endings, and cmd.exe loses labels in such a file.
cd /d "%~dp0"
set "PORT=%~1"
if "%PORT%"=="" set "PORT=8766"
set "URL=http://127.0.0.1:%PORT%/"
set "UP="
curl -s -o NUL --max-time 2 "%URL%" && set "UP=1"
if defined UP echo review: already running at %URL% (opening it)
if defined UP start "" "%URL%"
if defined UP exit /b 0
set "PY="
where py >NUL 2>NUL && set "PY=py -3"
if not defined PY where python >NUL 2>NUL && set "PY=python"
if not defined PY echo review: Python 3 was not found. Install it from python.org (tick "py launcher"), then double-click this again.
if not defined PY pause
if not defined PY exit /b 1
%PY% tools\review\review.py serve --port %PORT% --open
if errorlevel 1 pause
