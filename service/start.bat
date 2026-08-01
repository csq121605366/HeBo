@echo off
REM 启动 AgentScope 服务（端口 5000）
REM 使用 .venv 中的 Python，无需手动激活虚拟环境
cd /d "%~dp0"
".venv\Scripts\python.exe" main.py
pause
