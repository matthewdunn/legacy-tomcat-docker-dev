@echo off
echo.
echo =======================================
echo   Clean Unified Development Environment  
echo =======================================
echo.
echo ⚠️  WARNING: This will remove all containers, images, and volumes
echo ⚠️  You will need to rebuild from scratch next time
echo.
set /p confirm="Are you sure? (y/N): "
if /i not "%confirm%"=="y" (
    echo Cancelled.
    pause
    exit /b 0
)

echo.
echo 🧹 Stopping and removing containers...
docker-compose -f docker-compose-unified.yml down -v

echo.
echo 🗑️ Removing images...
docker rmi legacy-app-app 2>nul

echo.
echo 🧽 Cleaning up Docker system...
docker system prune -f

echo.
echo ✅ Complete cleanup finished!
echo 💡 Run start-dev.cmd to rebuild and start fresh
echo.
pause