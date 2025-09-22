#!/bin/bash

# Unified build watcher - runs in background, compiles directly to Tomcat classes
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SOURCE_DIR="/app/work-source"  # Use writable copy for building
CLASSES_DIR="/usr/local/tomcat/webapps/mcms/WEB-INF/classes"
BUILD_XML="${SOURCE_DIR}/WEB-INF/src/build.xml"
LOG_FILE="/app/logs/watcher.log"
WATCH_SOURCE_DIR="/app/legacy-app"  # Watch original read-only source

# Logging function
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${message}" | tee -a "${LOG_FILE}"
}

# Colored output function
print_status() {
    local color=$1
    local message=$2
    echo -e "${color}🔧 [WATCHER] ${message}${NC}"
    log "INFO" "${message}"
}

# Error handling
handle_error() {
    local exit_code=$?
    print_status "${RED}" "Build failed with exit code ${exit_code}"
    return $exit_code
}

trap 'handle_error' ERR

print_status "${GREEN}" "Starting unified build watcher"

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

# Build Java files
build_java() {
    print_status "${YELLOW}" "Compiling Java changes..."
    
    # Use original build.xml directly (like local development)
    if [[ -f "${BUILD_XML}" ]]; then
        cd "${SOURCE_DIR}/WEB-INF/src"
        
        # Set TOMCAT_HOME for the build
        export TOMCAT_HOME="/usr/local/tomcat"
        
        # Run incremental compilation using original build.xml
        if ant -f "${BUILD_XML}" compile; then
            print_status "${GREEN}" "Java compilation successful"
            return 0
        else
            print_status "${RED}" "Java compilation failed"
            return 1
        fi
    else
        print_status "${RED}" "Original build.xml not found: ${BUILD_XML}"
        return 1
    fi
}

# Copy static resources
copy_resources() {
    local changed_file=$1
    print_status "${YELLOW}" "Copying resource: $(basename "${changed_file}")"
    
    # Determine destination based on file location
    if [[ "${changed_file}" =~ /web/ ]]; then
        # Web resource - copy to ROOT
        local rel_path=${changed_file#${SOURCE_DIR}/web/}
        local dest_file="/usr/local/tomcat/webapps/ROOT/${rel_path}"
    else
        # Other resource - copy to classes
        local rel_path=${changed_file#${SOURCE_DIR}/WEB-INF/src/}
        local dest_file="${CLASSES_DIR}/${rel_path}"
    fi
    
    local dest_dir=$(dirname "${dest_file}")
    mkdir -p "${dest_dir}"
    
    if cp "${changed_file}" "${dest_file}"; then
        print_status "${GREEN}" "Resource copied: $(basename "${changed_file}")"
    else
        print_status "${RED}" "Failed to copy resource: $(basename "${changed_file}")"
    fi
}

# Copy WEB-INF configuration files
copy_config() {
    local changed_file=$1
    print_status "${YELLOW}" "Copying config: $(basename "${changed_file}")"
    
    local filename=$(basename "${changed_file}")
    local dest_file="/usr/local/tomcat/webapps/ROOT/WEB-INF/${filename}"
    
    if cp "${changed_file}" "${dest_file}"; then
        print_status "${GREEN}" "Config copied: ${filename}"
    else
        print_status "${RED}" "Failed to copy config: ${filename}"
    fi
}

# Process file change
process_change() {
    local file_path=$1
    local event_type=$2
    
    # Skip hidden files and build outputs
    if [[ "${file_path}" =~ /\\. ]] || [[ "${file_path}" =~ /classes/ ]] || [[ "${file_path}" =~ /dist/ ]]; then
        return 0
    fi
    
    print_status "${BLUE}" "Detected ${event_type}: $(basename "${file_path}")"
    
    # Sync changed file to writable copy first
    local rel_path=${file_path#${WATCH_SOURCE_DIR}/}
    local work_file="${SOURCE_DIR}/${rel_path}"
    local work_dir=$(dirname "${work_file}")
    mkdir -p "${work_dir}"
    cp "${file_path}" "${work_file}" 2>/dev/null || true
    
    if [[ "${file_path}" == *.java ]]; then
        # Java file changed - trigger compilation
        build_java
    elif [[ "${file_path}" =~ /web/ ]] || [[ "${file_path}" =~ /pages/ ]] || [[ "${file_path}" =~ /css/ ]] || [[ "${file_path}" =~ /jscript/ ]] || [[ "${file_path}" =~ /fonts/ ]] || [[ "${file_path}" =~ /vue/ ]]; then
        # Static resource changed - copy directly
        copy_resources "${work_file}"
    elif [[ "${file_path}" =~ /WEB-INF/.*\\.(xml|properties)$ ]]; then
        # Configuration file changed - copy to WEB-INF
        copy_config "${work_file}"
    else
        # Unknown file type - try to copy as resource
        copy_resources "${work_file}"
    fi
}

# Main watch function
watch_files() {
    print_status "${BLUE}" "Starting file watcher..."
    
    # Build watch directories - watch original read-only source
    local watch_dirs=()
    if [ -n "${WATCH_DIRS}" ]; then
        IFS=',' read -ra DIRS <<< "${WATCH_DIRS}"
        for dir in "${DIRS[@]}"; do
            # Replace /app/legacy-app with WATCH_SOURCE_DIR
            local watch_dir="${dir/\/app\/legacy-app/${WATCH_SOURCE_DIR}}"
            if [ -d "${watch_dir}" ]; then
                watch_dirs+=("${watch_dir}")
                print_status "${GREEN}" "Watching: ${watch_dir}"
            fi
        done
    else
        # Default directories - watch original source
        watch_dirs=("${WATCH_SOURCE_DIR}/WEB-INF/src" "${WATCH_SOURCE_DIR}/web" "${WATCH_SOURCE_DIR}/WEB-INF")
    fi
    
    if [ ${#watch_dirs[@]} -eq 0 ]; then
        print_status "${RED}" "No valid directories to watch!"
        return 1
    fi
    
    # Watch for changes
    inotifywait -m -r -e modify,create,delete,move \\
        --format '%w%f %e' \\
        "${watch_dirs[@]}" 2>/dev/null | \\
    while read file event; do
        process_change "${file}" "${event}"
    done
}

# Cleanup function
cleanup() {
    print_status "${YELLOW}" "Shutting down build watcher..."
    exit 0
}

trap cleanup SIGTERM SIGINT

# Wait a moment for initial setup to complete
sleep 5

# Start watching
print_status "${GREEN}" "Build watcher ready - monitoring for changes..."
watch_files