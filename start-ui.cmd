@echo off
rem Start the local web UI on http://127.0.0.1:8501
setlocal
cd /d "%~dp0"
".venv\Scripts\python.exe" -m streamlit run "app.py" --server.address 127.0.0.1 --server.port 8501
endlocal
