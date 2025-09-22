#!/bin/bash

# Unified entrypoint - handles both build watching and Tomcat startup
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
print_status() {
    local color=$1
    local message=$2
    echo -e "${color}🚀 [UNIFIED] ${message}${NC}"
}

# Configuration
SOURCE_DIR="/app/legacy-app"
CLASSES_DIR="/usr/local/tomcat/webapps/mcms/WEB-INF/classes"
BUILD_XML="${SOURCE_DIR}/WEB-INF/src/build.xml"
LOG_FILE="/app/logs/unified.log"

print_status "${GREEN}" "Starting unified container (build + runtime)"

# Setup logging
mkdir -p "$(dirname "${LOG_FILE}")"
exec > >(tee -a "${LOG_FILE}")
exec 2>&1

# Setup Docker templates if needed
if [[ -d "/app/templates" ]] && [[ -f "/app/templates/setup-docker-templates.sh" ]]; then
    print_status "${BLUE}" "Setting up Docker templates..."
    cd /app/templates
    ./setup-docker-templates.sh
    print_status "${GREEN}" "Docker templates configured"
fi

# Ensure Redis JAR is available for compilation
print_status "${BLUE}" "Setting up build dependencies..."
# Copy application source to writable location for building
WORK_DIR="/app/work-source"
mkdir -p "${WORK_DIR}"
cp -r "${SOURCE_DIR}"/* "${WORK_DIR}/"
# Update SOURCE_DIR to point to writable copy
SOURCE_DIR="${WORK_DIR}"
# Update CLASSES_DIR to use new source location
BUILD_XML="${SOURCE_DIR}/WEB-INF/src/build.xml"

# Create build/lib directory and copy Redis JAR
mkdir -p "${SOURCE_DIR}/WEB-INF/src/build/lib"
if [[ -f "/usr/local/tomcat/lib/redisson-all-3.19.3.jar" ]]; then
    cp "/usr/local/tomcat/lib/redisson-all-3.19.3.jar" "${SOURCE_DIR}/WEB-INF/src/build/lib/"
    print_status "${GREEN}" "Redis JAR available for compilation"
else
    print_status "${YELLOW}" "Redis JAR not found in Tomcat lib"
fi

# Create necessary directories for /mcms deployment
print_status "${BLUE}" "Setting up application structure..."
mkdir -p "${CLASSES_DIR}"
mkdir -p "/usr/local/tomcat/webapps/mcms/WEB-INF"
mkdir -p "/usr/local/tomcat/webapps/mcms/WEB-INF/lib"

# Copy application to webapps/mcms (correct deployment path)
print_status "${BLUE}" "Setting up application in Tomcat..."
if [[ -d "${SOURCE_DIR}" ]]; then
    # Copy JSP files and web resources from root directory
    cp "${SOURCE_DIR}"/*.jsp /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp "${SOURCE_DIR}"/*.html /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp "${SOURCE_DIR}"/favicon.ico /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    
    # Copy web resource directories
    cp -r "${SOURCE_DIR}/css" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp -r "${SOURCE_DIR}/jscript" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp -r "${SOURCE_DIR}/fonts" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp -r "${SOURCE_DIR}/pages" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp -r "${SOURCE_DIR}/vue" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    cp -r "${SOURCE_DIR}/jcss" /usr/local/tomcat/webapps/mcms/ 2>/dev/null || true
    
    # Copy WEB-INF structure (excluding src which we'll compile)
    if [[ -d "${SOURCE_DIR}/WEB-INF" ]]; then
        cp -r "${SOURCE_DIR}/WEB-INF"/* /usr/local/tomcat/webapps/mcms/WEB-INF/ 2>/dev/null || true
        # Remove classes directory - we'll create fresh compiled classes
        rm -rf /usr/local/tomcat/webapps/mcms/WEB-INF/classes/*
    fi
    
    print_status "${GREEN}" "Application structure ready"
else
    print_status "${YELLOW}" "Source directory not found: ${SOURCE_DIR}"
fi

# Configure environment variables for database
if [[ -n "${DB_HOST}" ]] && [[ -n "${DB_NAME}" ]] && [[ -n "${DB_USER}" ]]; then
    print_status "${BLUE}" "Configuring database connection..."
    export CATALINA_OPTS="${CATALINA_OPTS} -Ddb.host=${DB_HOST} -Ddb.name=${DB_NAME} -Ddb.user=${DB_USER}"
    if [[ -n "${DB_PASSWORD}" ]]; then
        export CATALINA_OPTS="${CATALINA_OPTS} -Ddb.password=${DB_PASSWORD}"
    fi
    print_status "${GREEN}" "Database configuration applied"
fi

# Set development mode flags
if [[ "${DEV_MODE}" == "hot" ]]; then
    print_status "${GREEN}" "Hot reload mode enabled"
    export CATALINA_OPTS="${CATALINA_OPTS} -Ddev.mode=true -Dreload.enabled=true"
fi

# Create modified build.xml that compiles directly to Tomcat classes directory
create_unified_build_xml() {
    local unified_build_xml="${SOURCE_DIR}/WEB-INF/src/build-unified.xml"
    
    if [[ -f "${BUILD_XML}" ]]; then
        # Copy existing build.xml and modify the classes.dir property
        sed "s|value=\"/app/build-output\"|value=\"${CLASSES_DIR}\"|g" \
            "${BUILD_XML}" > "${unified_build_xml}"
        
        # Add Redis exclusions if they don't already exist
        if ! grep -q "RedisFileStoreImpl.java" "${unified_build_xml}"; then
            sed -i '/<include name=".*\.java" \/>/a\            <!-- Exclude Redis files - dependencies not available -->\
            <exclude name="**/RedisFileStoreImpl.java" />\
            <exclude name="**/SessionStoreRedis.java" />' "${unified_build_xml}"
        fi
        
        echo "${unified_build_xml}"
    else
        echo ""
    fi
}

# Perform initial build using ORIGINAL build.xml (exactly like local)
print_status "${BLUE}" "Starting build using ORIGINAL build.xml (like local)..."
ORIGINAL_BUILD_XML="${SOURCE_DIR}/WEB-INF/src/build.xml"
if [[ -f "${ORIGINAL_BUILD_XML}" ]]; then
    cd "${SOURCE_DIR}/WEB-INF/src"
    
    # Set TOMCAT_HOME for the build
    export TOMCAT_HOME="/usr/local/tomcat"
    
    # Run the EXACT same command as local: ant package
    if ant -f "${ORIGINAL_BUILD_XML}" package; then
        print_status "${GREEN}" "Original build.xml package successful!"
        
        # Copy compiled classes to Tomcat (like local deployment)
        print_status "${BLUE}" "Deploying to Tomcat webapps..."
        if [[ -d "${SOURCE_DIR}/WEB-INF/classes" ]]; then
            # Force copy all classes
            cp -rf "${SOURCE_DIR}/WEB-INF/classes"/* "${CLASSES_DIR}/" || true
            
            # Verify critical classes copied
            if [[ -f "${CLASSES_DIR}/org/cms/module/SessionManager.class" ]]; then
                print_status "${GREEN}" "SessionManager deployed successfully"
            else
                print_status "${RED}" "SessionManager missing - copying manually"
                mkdir -p "${CLASSES_DIR}/org/cms/module"
                cp "${SOURCE_DIR}/WEB-INF/classes/org/cms/module/SessionManager.class" "${CLASSES_DIR}/org/cms/module/" || true
            fi
            
            # Count deployed classes
            class_count=$(find "${CLASSES_DIR}" -name "*.class" | wc -l)
            print_status "${GREEN}" "Application deployed: ${class_count} classes to Tomcat"
        fi
    else
        print_status "${RED}" "Original build.xml package failed"
    fi
else
    print_status "${YELLOW}" "Original build file not found: ${ORIGINAL_BUILD_XML}"
fi

# Start build watcher in background
if [[ -f "/app/scripts/unified-watcher.sh" ]]; then
    print_status "${BLUE}" "Starting background build watcher..."
    /app/scripts/unified-watcher.sh &
    WATCHER_PID=$!
    print_status "${GREEN}" "Build watcher started (PID: ${WATCHER_PID})"
else
    print_status "${YELLOW}" "Build watcher script not found"
fi

# Cleanup function
cleanup() {
    print_status "${YELLOW}" "Shutting down unified container..."
    if [[ -n "${WATCHER_PID}" ]]; then
        kill ${WATCHER_PID} 2>/dev/null || true
    fi
    exit 0
}

trap cleanup SIGTERM SIGINT

print_status "${GREEN}" "Starting Tomcat server..."
print_status "${BLUE}" "Application will be available at: http://localhost:8080"
print_status "${BLUE}" "Debug port available at: localhost:8000"

# Execute the main command (Tomcat)
exec "$@"