@echo off
echo.
echo =======================================
echo   Stopping Unified Development Environment
echo =======================================
echo.
echo Stopping unified container (preserving data for tomorrow)...
docker-compose -f docker-compose-unified.yml stop
echo.
echo Unified development environment stopped.
echo To start again tomorrow, run: start-dev.cmd
echo.
pause