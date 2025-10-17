#!/bin/bash

# =============================================================================
# PROJECT RENAME CONFIGURATION - UPDATE THESE VARIABLES FOR YOUR PROJECT
# =============================================================================

# Source project directory (the original project)
SOURCE_PROJECT="/Users/erasmus.aldum/Library/CloudStorage/OneDrive-Absa/Documents1/Repos/BTR/Cib.InformationServices.IntradayConsumer"

# Target directory (where the renamed project will be created)
TARGET_PROJECT="/Users/erasmus.aldum/Library/CloudStorage/OneDrive-Absa/Documents1/Repos/BTR/Cib.InformationServices.IntradayConsumer_RENAMED"

# What to find and replace (main namespace)
FIND_MAIN="ChannelServices.IntradayConsumer"
REPLACE_MAIN="InformationServices.IntradayConsumer"

# Additional variations to process
FIND_KEBAB="channelservices-intradayconsumer"
REPLACE_KEBAB="informationservices-intradayconsumer"

FIND_UNDERSCORE="ChannelServices_IntradayConsumer"
REPLACE_UNDERSCORE="InformationServices_IntradayConsumer"

# File extensions to process content (space-separated)
FILE_EXTENSIONS="*.cs *.csproj *.sln *.json *.xml *.config *.md *.txt *.yml *.yaml *.js *.ts *.tsx *.jsx *.html *.css *.scss"

# Directories/files to exclude from copying (space-separated)
EXCLUDE_PATTERNS="node_modules .git bin obj .vs .vscode *.log *.tmp"

# =============================================================================
# SCRIPT EXECUTION (DO NOT MODIFY BELOW THIS LINE)
# =============================================================================

set -e  # Exit on any error

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log() {
    echo -e "${GREEN}[$(date +'%H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

success() {
    echo -e "${CYAN}[SUCCESS]${NC} $1"
}

# Function to validate prerequisites
validate_prerequisites() {
    log "Validating prerequisites..."
    
    # Check if source directory exists
    if [ ! -d "$SOURCE_PROJECT" ]; then
        error "Source project directory does not exist: $SOURCE_PROJECT"
        exit 1
    fi
    
    # Check if target directory already exists
    if [ -d "$TARGET_PROJECT" ]; then
        warn "Target directory already exists: $TARGET_PROJECT"
        read -p "Do you want to remove it and continue? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            log "Removing existing target directory..."
            rm -rf "$TARGET_PROJECT"
        else
            error "Aborting to prevent overwriting existing directory"
            exit 1
        fi
    fi
    
    # Check if we have write permissions for target parent directory
    local target_parent=$(dirname "$TARGET_PROJECT")
    if [ ! -w "$target_parent" ]; then
        error "No write permission for target parent directory: $target_parent"
        exit 1
    fi
    
    log "Prerequisites validated ✓"
}

# Function to rename a single path component
rename_path_component() {
    local original="$1"
    local renamed="$original"
    
    # Apply all renaming rules
    renamed=$(echo "$renamed" | sed "s|$FIND_MAIN|$REPLACE_MAIN|g")
    renamed=$(echo "$renamed" | sed "s|$FIND_KEBAB|$REPLACE_KEBAB|g")
    renamed=$(echo "$renamed" | sed "s|$FIND_UNDERSCORE|$REPLACE_UNDERSCORE|g")
    
    echo "$renamed"
}

# Function to check if path should be excluded
should_exclude() {
    local path="$1"
    local basename_path=$(basename "$path")
    
    for pattern in $EXCLUDE_PATTERNS; do
        case "$basename_path" in
            $pattern)
                return 0  # Should exclude
                ;;
        esac
    done
    
    return 1  # Should not exclude
}

# Function to copy and rename directory structure
copy_and_rename_structure() {
    log "Copying and renaming directory structure..."
    
    local copied_dirs=0
    local copied_files=0
    local renamed_items=0
    
    # Create target root directory
    mkdir -p "$TARGET_PROJECT"
    log "Created target directory: $TARGET_PROJECT"
    
    # Find all directories in source (excluding patterns)
    find "$SOURCE_PROJECT" -type d | while read -r source_dir; do
        # Skip if should be excluded
        if should_exclude "$source_dir"; then
            info "Excluding directory: $(basename "$source_dir")"
            continue
        fi
        
        # Calculate relative path from source root
        local rel_path="${source_dir#$SOURCE_PROJECT}"
        rel_path="${rel_path#/}"  # Remove leading slash if present
        
        if [ -n "$rel_path" ]; then
            # Rename each path component
            local new_rel_path=""
            local IFS='/'
            for component in $rel_path; do
                local renamed_component=$(rename_path_component "$component")
                if [ -n "$new_rel_path" ]; then
                    new_rel_path="$new_rel_path/$renamed_component"
                else
                    new_rel_path="$renamed_component"
                fi
                
                if [ "$component" != "$renamed_component" ]; then
                    ((renamed_items++))
                fi
            done
            
            # Create target directory
            local target_dir="$TARGET_PROJECT/$new_rel_path"
            mkdir -p "$target_dir"
            ((copied_dirs++))
            
            if [ "$rel_path" != "$new_rel_path" ]; then
                info "Directory: $rel_path → $new_rel_path"
            fi
        fi
    done
    
    log "Created $copied_dirs directories"
    
    # Find and copy all files
    find "$SOURCE_PROJECT" -type f | while read -r source_file; do
        # Skip if should be excluded
        if should_exclude "$source_file"; then
            continue
        fi
        
        # Calculate relative path from source root
        local rel_path="${source_file#$SOURCE_PROJECT}"
        rel_path="${rel_path#/}"  # Remove leading slash if present
        
        # Rename directory components in path
        local new_rel_path=""
        local dir_path=$(dirname "$rel_path")
        local file_name=$(basename "$rel_path")
        
        # Rename directory path
        if [ "$dir_path" != "." ]; then
            local IFS='/'
            for component in $dir_path; do
                local renamed_component=$(rename_path_component "$component")
                if [ -n "$new_rel_path" ]; then
                    new_rel_path="$new_rel_path/$renamed_component"
                else
                    new_rel_path="$renamed_component"
                fi
            done
        fi
        
        # Rename file name
        local new_file_name=$(rename_path_component "$file_name")
        
        # Construct full new path
        if [ -n "$new_rel_path" ]; then
            local target_file="$TARGET_PROJECT/$new_rel_path/$new_file_name"
        else
            local target_file="$TARGET_PROJECT/$new_file_name"
        fi
        
        # Copy file
        cp "$source_file" "$target_file"
        ((copied_files++))
        
        if [ "$rel_path" != "${target_file#$TARGET_PROJECT/}" ]; then
            info "File: $rel_path → ${target_file#$TARGET_PROJECT/}"
            ((renamed_items++))
        fi
    done
    
    log "Copied $copied_files files"
    log "Renamed $renamed_items items during copy"
}

# Function to update file contents
update_file_contents() {
    log "Updating file contents in target directory..."
    
    local updated_files=0
    
    # Build find command with configurable file extensions
    local find_cmd="find \"$TARGET_PROJECT\" -type f \("
    local first=true
    for ext in $FILE_EXTENSIONS; do
        if [ "$first" = true ]; then
            find_cmd="$find_cmd -name \"$ext\""
            first=false
        else
            find_cmd="$find_cmd -o -name \"$ext\""
        fi
    done
    find_cmd="$find_cmd \)"
    
    # Process each variation
    local variations=(
        "$FIND_MAIN:$REPLACE_MAIN"
        "$FIND_KEBAB:$REPLACE_KEBAB"
        "$FIND_UNDERSCORE:$REPLACE_UNDERSCORE"
    )
    
    for variation in "${variations[@]}"; do
        local find_text=$(echo "$variation" | cut -d':' -f1)
        local replace_text=$(echo "$variation" | cut -d':' -f2)
        
        info "Replacing '$find_text' → '$replace_text' in file contents"
        
        eval "$find_cmd" | while read -r file; do
            if grep -l "$find_text" "$file" 2>/dev/null; then
                info "  Updating: ${file#$TARGET_PROJECT/}"
                
                # Use a temporary file for safer replacement
                local temp_file=$(mktemp)
                sed "s|$find_text|$replace_text|g" "$file" > "$temp_file"
                mv "$temp_file" "$file"
                ((updated_files++))
            fi
        done
    done
    
    log "Updated content in files"
}

# Function to verify the result
verify_result() {
    log "Verifying the renamed project..."
    
    # Count files and directories
    local total_files=$(find "$TARGET_PROJECT" -type f | wc -l | tr -d ' ')
    local total_dirs=$(find "$TARGET_PROJECT" -type d | wc -l | tr -d ' ')
    
    # Check for remaining old references
    local remaining=0
    for find_text in "$FIND_MAIN" "$FIND_KEBAB" "$FIND_UNDERSCORE"; do
        local count=$(find "$TARGET_PROJECT" -type f \( -name "*.cs" -o -name "*.csproj" -o -name "*.sln" \) -exec grep -l "$find_text" {} \; 2>/dev/null | wc -l | tr -d ' ')
        remaining=$((remaining + count))
    done
    
    success "Verification Results:"
    info "  Total files: $total_files"
    info "  Total directories: $total_dirs"
    
    if [ "$remaining" -gt 0 ]; then
        warn "  Found $remaining files still containing old references"
    else
        success "  ✓ No old references found in code files"
    fi
    
    success "  ✓ Renamed project created at: $TARGET_PROJECT"
}

# Main execution function
main() {
    echo -e "${CYAN}"
    echo "=========================================="
    echo "  Two-Folder Project Rename Script"
    echo "=========================================="
    echo -e "${NC}"
    
    log "Starting two-folder rename process..."
    info "Source: $SOURCE_PROJECT"
    info "Target: $TARGET_PROJECT"
    info "Main rename: '$FIND_MAIN' → '$REPLACE_MAIN'"
    
    # Execute phases
    validate_prerequisites
    copy_and_rename_structure
    update_file_contents
    verify_result
    
    echo
    success "🎉 Project rename completed successfully!"
    echo
    info "Next steps:"
    info "1. Review the renamed project at: $TARGET_PROJECT"
    info "2. Test the renamed project to ensure everything works"
    info "3. If satisfied, you can:"
    info "   - Delete the original: rm -rf '$SOURCE_PROJECT'"
    info "   - Move renamed to original location: mv '$TARGET_PROJECT' '$SOURCE_PROJECT'"
    info "4. Initialize Git in the new project if needed"
    echo
}

# Execute main function
main "$@"
