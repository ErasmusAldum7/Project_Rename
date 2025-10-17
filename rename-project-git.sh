#!/bin/bash

# =============================================================================
# PROJECT RENAME CONFIGURATION - UPDATE THESE VARIABLES FOR YOUR PROJECT
# =============================================================================

# Project directory path (absolute path to your project root)
PROJECT_DIRECTORY="/Users/erasmus.aldum/Library/CloudStorage/OneDrive-Absa/Documents1/Repos/BTR/Cib.InformationServices.IntradayConsumer"

# What to find and replace (main namespace)
FIND_MAIN="ChannelServices.IntradayConsumer"
REPLACE_MAIN="InformationServices.IntradayConsumer"

# Additional variations to process (add more as needed)
FIND_KEBAB="channelservices-intradayconsumer"
REPLACE_KEBAB="informationservices-intradayconsumer"

FIND_UNDERSCORE="ChannelServices_IntradayConsumer"
REPLACE_UNDERSCORE="InformationServices_IntradayConsumer"

# File extensions to process (space-separated)
FILE_EXTENSIONS="*.cs *.csproj *.sln *.json *.xml *.config *.md *.txt *.yml *.yaml"

# =============================================================================
# SCRIPT EXECUTION (DO NOT MODIFY BELOW THIS LINE)
# =============================================================================

# For backward compatibility
directory="$PROJECT_DIRECTORY"

set -e  # Exit on any error

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[$(date +'%H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Git status check function
check_git_status() {
    if [ -d ".git" ]; then
        log "Git repository detected ✓"
        local status=$(git status --porcelain | wc -l | tr -d ' ')
        if [ "$status" -gt 0 ]; then
            warn "You have $status uncommitted changes"
            warn "Consider committing your changes first: git add . && git commit -m 'Before rename'"
        else
            log "Working directory is clean ✓"
        fi
    else
        warn "No Git repository found - make sure you're in the right directory"
    fi
}

# Function to replace directories, files and contents
replace_directories_and_files_and_contents() {
    local findthis="$1"
    local replacewith="$2"
    
    log "Processing: '$findthis' → '$replacewith'"
    
    # 1. Replace content in files FIRST (before renaming anything)
    log "Updating file contents..."
    
    # Build find command with configurable file extensions
    local find_cmd="find . -type f \("
    local first=true
    for ext in $FILE_EXTENSIONS; do
        if [ "$first" = true ]; then
            find_cmd="$find_cmd -name \"$ext\""
            first=false
        else
            find_cmd="$find_cmd -o -name \"$ext\""
        fi
    done
    find_cmd="$find_cmd \) -print0"
    
    eval "$find_cmd" | while IFS= read -r -d '' file; do
        if grep -l "$findthis" "$file" 2>/dev/null; then
            echo "  Updating: $file"
            # Use a temporary file for safer replacement
            local temp_file=$(mktemp)
            sed "s|$findthis|$replacewith|g" "$file" > "$temp_file"
            mv "$temp_file" "$file"
        fi
    done
    
    # 2. Replace file names (process deepest paths first)
    log "Renaming files..."
    find . -type f -name "*$findthis*" | sort -r | while IFS= read -r file; do
        local newname=$(echo "$file" | sed "s|$findthis|$replacewith|g")
        if [ "$file" != "$newname" ]; then
            echo "  Renaming file: $(basename "$file") → $(basename "$newname")"
            mv "$file" "$newname"
        fi
    done
    
    # 3. Replace directory names (process deepest directories first)
    log "Renaming directories..."
    find . -type d -name "*$findthis*" | sort -r | while IFS= read -r dir; do
        local newname=$(echo "$dir" | sed "s|$findthis|$replacewith|g")
        if [ "$dir" != "$newname" ]; then
            echo "  Renaming directory: $(basename "$dir") → $(basename "$newname")"
            mv "$dir" "$newname"
        fi
    done
}

# Validation function
validate_directory() {
    if [ ! -d "$directory" ]; then
        error "Directory does not exist: $directory"
        error "Please update the 'directory' variable in this script"
        exit 1
    fi
    
    if [ ! -w "$directory" ]; then
        error "No write permission for directory: $directory"
        exit 1
    fi
}

# Main execution
echo "=========================================="
echo "  Project Rename Script"
echo "=========================================="

log "Target directory: $directory"

# Validate
validate_directory

# Change to target directory
cd "$directory" || { error "Failed to change to directory: $directory"; exit 1; }
log "Changed to directory: $(pwd)"

# Check Git status
check_git_status

# Execute replacements
log "Starting rename process..."

# Replace the main namespace (most important)
replace_directories_and_files_and_contents "$FIND_MAIN" "$REPLACE_MAIN"

# Replace kebab-case versions
replace_directories_and_files_and_contents "$FIND_KEBAB" "$REPLACE_KEBAB"

# Replace underscore versions
replace_directories_and_files_and_contents "$FIND_UNDERSCORE" "$REPLACE_UNDERSCORE"

# Verify no old references remain
log "Verifying changes..."
remaining=$(find . -type f \( -name "*.cs" -o -name "*.csproj" -o -name "*.sln" \) -exec grep -l "$FIND_MAIN" {} \; 2>/dev/null | wc -l | tr -d ' ')

if [ "$remaining" -gt 0 ]; then
    warn "Found $remaining files still containing '$FIND_MAIN'"
else
    log "Verification complete: No old references found ✓"
fi

log "Rename process completed successfully! ✅"
log "Run 'git status' to see all the changes made"
log "Consider committing: git add . && git commit -m 'Rename $FIND_MAIN to $REPLACE_MAIN'"

echo "=========================================="