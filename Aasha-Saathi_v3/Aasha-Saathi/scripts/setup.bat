@echo off
cd /d %~dp0..
py -m venv .venv
.venv\Scripts\pip install -r backend\requirements-dev.txt
