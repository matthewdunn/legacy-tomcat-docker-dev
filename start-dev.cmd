@echo off
echo 🚀 Starting Unified Development Environment
echo ===========================================
echo.

:: Start unified container
echo 📦 Starting unified container (build + runtime)...
docker-compose -f docker-compose-unified.yml up -d

:: Wait for application to be ready
echo ⏳ Waiting for initial build and startup...
echo    This may take 2-3 minutes for first-time build...
timeout /t 10 /nobreak >nul

:: Check status
echo 📊 Checking container status...
docker ps --filter "name=legacy-app-unified" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo.
echo 🎯 Unified Workflow Features:
echo ===========================
echo 1. ✅ JSP Hot Reload: Edit .jsp files and refresh browser (instant)
echo 2. ✅ Java Auto Compilation: Edit .java files and save (3-5 seconds)
echo 3. ✅ Resource Auto Copy: Edit CSS/JS/images (instant)
echo 4. 🐛 Debug: Connect IntelliJ to localhost:8000
echo 5. 🌐 Application: http://localhost:8080/mcms/
echo.
echo 🔐 Default Login Credentials:
echo ============================
echo Username: sysadm
echo Password: password
echo.
echo 💡 All file watching is automatic - just save and it compiles!
echo 📋 View logs: docker logs -f legacy-app-unified
echo.