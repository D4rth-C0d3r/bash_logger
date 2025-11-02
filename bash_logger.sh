#!/usr/bin/env bash

################################################################################
# Bash Logger - A simple yet powerful logging library for bash scripts
# 
# Description:
#   A lightweight logging library that provides structured logging with 
#   multiple log levels, automatic rotation, and customizable output.
#
# Usage:
#   Source this script in your bash script:
#   source bash_logger.sh
#
#   Then use the logging functions:
#   log_info "This is an info message"
#   log_warning "This is a warning"
#   log_error "This is an error"
#   log_debug "This is a debug message"
#
#   Custom log file:
#   logger_init "/path/to/mylogfile.log"
#   
#   Sub-scripts will automatically inherit the log file from parent script.
################################################################################

# Version
readonly LOGGER_VERSION="1.0.0"

################################################################################
# Configuration Variables
################################################################################

# Default log file configuration (can be overridden before sourcing)
: "${LOG_FILE_ROOT_DIR:=/tmp/bash_logger}"
: "${LOG_FILE_MAX_SIZE_KB:=10240}"  # 10 MB default
: "${LOG_LEVEL:=INFO}"              # Default log level
: "${LOG_TO_CONSOLE:=true}"         # Log to console by default
: "${LOG_TO_FILE:=true}"            # Log to file by default
: "${LOG_COLORS:=true}"             # Use colors in console output
: "${LOG_SHOW_CALLER:=true}"        # Show script name and line number
: "${LOG_DATE_FORMAT:=%Y-%m-%d %H:%M:%S}"
: "${LOG_COMMAND_TRACE:=false}"     # Disable command tracing by default

################################################################################
# Color Codes (for terminal output)
################################################################################

if [[ "$LOG_COLORS" == "true" ]]; then
    readonly COLOR_RESET='\033[0m'
    readonly COLOR_RED='\033[0;31m'
    readonly COLOR_YELLOW='\033[0;33m'
    readonly COLOR_GREEN='\033[0;32m'
    readonly COLOR_BLUE='\033[0;34m'
    readonly COLOR_CYAN='\033[0;36m'
    readonly COLOR_GRAY='\033[0;90m'
else
    readonly COLOR_RESET=''
    readonly COLOR_RED=''
    readonly COLOR_YELLOW=''
    readonly COLOR_GREEN=''
    readonly COLOR_BLUE=''
    readonly COLOR_CYAN=''
    readonly COLOR_GRAY=''
fi

################################################################################
# Log Level Priority (for filtering)
################################################################################

declare -A LOG_LEVEL_PRIORITY=(
    [TRACE]=0
    [DEBUG]=1
    [INFO]=2
    [WARN]=3
    [ERROR]=4
    [FATAL]=5
)

################################################################################
# Initialize Log File
################################################################################

logger_init() {
    local custom_log_file="$1"
    
    # If LOG_FILE is already set (from parent script), don't override it
    # unless a custom log file is explicitly provided
    if [[ -n "$custom_log_file" ]]; then
        # Custom log file provided - use it
        local log_dir=$(dirname "$custom_log_file")
        mkdir -p "$log_dir"
        LOG_FILE="$custom_log_file"
        export LOG_FILE
        log_debug "Custom log file set: $LOG_FILE"
    elif [[ -z "$LOG_FILE" ]]; then
        # No log file set yet - create default one
        if [[ "$LOG_TO_FILE" == "true" ]]; then
            # Create daily log directory
            local current_date=$(date '+%Y-%m-%d')
            local daily_log_dir="${LOG_FILE_ROOT_DIR}/${current_date}"
            mkdir -p "$daily_log_dir"

            # Create log file with timestamp
            local timestamp=$(date '+%H-%M-%S')
            LOG_FILE="${daily_log_dir}/log_${timestamp}.log"
            export LOG_FILE
            log_debug "Default log file created: $LOG_FILE"
        fi
    else
        # LOG_FILE already set (inherited from parent) - use it
        log_debug "Using inherited log file: $LOG_FILE (from parent script)"
    fi
}

################################################################################
# Core Logging Function
################################################################################

_log() {
    local level="$1"
    shift
    local message="$*"
    
    # Check if this log level should be printed
    local current_priority="${LOG_LEVEL_PRIORITY[$LOG_LEVEL]:-2}"
    local message_priority="${LOG_LEVEL_PRIORITY[$level]:-2}"
    
    if (( message_priority < current_priority )); then
        return 0
    fi
    
    # Get caller information
    local caller_info=""
    if [[ "$LOG_SHOW_CALLER" == "true" ]]; then
        local script_name=$(basename "${BASH_SOURCE[2]}")
        local line_number="${BASH_LINENO[1]}"
        caller_info="[$script_name:$line_number]"
    fi
    
    # Format timestamp
    local timestamp=$(date +"$LOG_DATE_FORMAT")
    
    # Choose color based on log level
    local color="$COLOR_RESET"
    case "$level" in
        TRACE) color="$COLOR_GRAY" ;;
        DEBUG) color="$COLOR_CYAN" ;;
        INFO)  color="$COLOR_GREEN" ;;
        WARN)  color="$COLOR_YELLOW" ;;
        ERROR) color="$COLOR_RED" ;;
        FATAL) color="$COLOR_RED" ;;
    esac
    
    # Format log message
    local log_entry="[$timestamp] [$level] $caller_info - $message"
    local colored_entry="${color}[$timestamp] [$level]${COLOR_RESET} $caller_info - $message"
    
    # Output to console
    if [[ "$LOG_TO_CONSOLE" == "true" ]]; then
        if [[ "$LOG_COLORS" == "true" ]]; then
            echo -e "$colored_entry" >&2
        else
            echo "$log_entry" >&2
        fi
    fi
    
    # Output to file
    if [[ "$LOG_TO_FILE" == "true" && -n "$LOG_FILE" ]]; then
        echo "$log_entry" >> "$LOG_FILE"
        _rotate_log
    fi
}

################################################################################
# Convenience Logging Functions
################################################################################

log_trace() {
    _log "TRACE" "$@"
}

log_debug() {
    _log "DEBUG" "$@"
}

log_info() {
    _log "INFO" "$@"
}

log_warn() {
    _log "WARN" "$@"
}

log_warning() {
    log_warn "$@"
}

log_error() {
    _log "ERROR" "$@"
}

log_fatal() {
    _log "FATAL" "$@"
}

################################################################################
# Log Rotation
################################################################################

_rotate_log() {
    if [[ ! -f "$LOG_FILE" ]]; then
        return 0
    fi
    
    local size=$(du -k "$LOG_FILE" 2>/dev/null | cut -f1)
    if [[ -z "$size" ]]; then
        return 0
    fi
    
    if (( size >= LOG_FILE_MAX_SIZE_KB )); then
        local backup_file="${LOG_FILE}.$(date '+%Y%m%d_%H%M%S').bak"
        mv "$LOG_FILE" "$backup_file"
        touch "$LOG_FILE"
        log_info "Log file rotated to: $(basename "$backup_file")"
    fi
}

################################################################################
# Command Tracing (Optional)
################################################################################

_log_command() {
    local expanded_command="$1"
    if [[ "$LOG_TO_FILE" == "true" && -n "$LOG_FILE" ]]; then
        local timestamp=$(date +"$LOG_DATE_FORMAT")
        echo "[$timestamp] [COMMAND] - $expanded_command" >> "$LOG_FILE"
    fi
}

logger_enable_command_trace() {
    export LOG_COMMAND_TRACE=true
    trap '[[ $BASH_COMMAND != _log* && $BASH_COMMAND != log_* && $BASH_COMMAND != _rotate_log* ]] && _log_command "$(eval echo "$BASH_COMMAND")"' DEBUG
    log_debug "Command tracing enabled"
}

logger_disable_command_trace() {
    export LOG_COMMAND_TRACE=false
    trap - DEBUG
    log_debug "Command tracing disabled"
}

# Check if command tracing was enabled in parent script and re-enable it
_setup_command_trace() {
    if [[ "$LOG_COMMAND_TRACE" == "true" ]]; then
        trap '[[ $BASH_COMMAND != _log* && $BASH_COMMAND != log_* && $BASH_COMMAND != _rotate_log* ]] && _log_command "$(eval echo "$BASH_COMMAND")"' DEBUG
        log_trace "Command tracing inherited and enabled"
    fi
}

################################################################################
# Utility Functions
################################################################################

logger_set_level() {
    local new_level="${1^^}"  # Convert to uppercase
    if [[ -n "${LOG_LEVEL_PRIORITY[$new_level]}" ]]; then
        LOG_LEVEL="$new_level"
        log_debug "Log level set to: $LOG_LEVEL"
    else
        log_error "Invalid log level: $new_level. Valid levels: TRACE, DEBUG, INFO, WARN, ERROR, FATAL"
        return 1
    fi
}

logger_get_file() {
    echo "$LOG_FILE"
}

logger_version() {
    echo "Bash Logger v${LOGGER_VERSION}"
}

logger_help() {
    cat << 'EOF'
Bash Logger - Simple and Powerful Logging for Bash Scripts

USAGE:
    # Basic usage with default log file
    source bash_logger.sh
    log_info "Your message here"
    
    # Custom log file
    source bash_logger.sh
    logger_init "/var/log/myapp/custom.log"
    log_info "Logging to custom file"
    
    # Sub-scripts automatically inherit parent's log file
    # main.sh:
    source bash_logger.sh
    logger_init "/var/log/myapp.log"
    ./subscript.sh  # Will use same log file
    
    # subscript.sh:
    source bash_logger.sh  # Automatically uses parent's log file
    log_info "This goes to the same log file"

CONFIGURATION (set before sourcing):
    LOG_FILE_ROOT_DIR      - Root directory for logs (default: /tmp/bash_logger)
    LOG_FILE_MAX_SIZE_KB   - Max log file size in KB (default: 10240)
    LOG_LEVEL              - Minimum log level (default: INFO)
    LOG_TO_CONSOLE         - Log to console (default: true)
    LOG_TO_FILE            - Log to file (default: true)
    LOG_COLORS             - Use colors in console (default: true)
    LOG_SHOW_CALLER        - Show script name and line (default: true)
    LOG_DATE_FORMAT        - Date format (default: %Y-%m-%d %H:%M:%S)

LOGGING FUNCTIONS:
    log_trace "message"    - Trace level (most verbose)
    log_debug "message"    - Debug information
    log_info "message"     - Informational messages
    log_warn "message"     - Warning messages
    log_error "message"    - Error messages
    log_fatal "message"    - Fatal errors

UTILITY FUNCTIONS:
    logger_init [path]               - Initialize with optional custom log file
    logger_set_level LEVEL           - Change log level dynamically
    logger_enable_command_trace      - Enable command tracing (inherited by sub-scripts)
    logger_disable_command_trace     - Disable command tracing
    logger_get_file                  - Get current log file path
    logger_version                   - Show version
    logger_help                      - Show this help

EXAMPLES:
    # Example 1: Basic usage
    source bash_logger.sh
    log_info "Application started"
    
    # Example 2: Custom log file
    source bash_logger.sh
    logger_init "/var/log/myapp/app.log"
    log_info "Using custom log file"
    
    # Example 3: Custom configuration
    LOG_LEVEL=DEBUG
    LOG_FILE_ROOT_DIR="/var/log/myapp"
    source bash_logger.sh
    
    # Example 4: Main script with sub-scripts
    # main.sh:
    #!/bin/bash
    source bash_logger.sh
    logger_init "/var/log/myproject/main.log"
    log_info "Main script started"
    ./process_data.sh
    ./send_report.sh
    log_info "Main script completed"
    
    # process_data.sh:
    #!/bin/bash
    source bash_logger.sh  # Inherits parent's log file
    log_info "Processing data..."
    
    # send_report.sh:
    #!/bin/bash
    source bash_logger.sh  # Inherits parent's log file
    log_info "Sending report..."
    
    # All logs go to /var/log/myproject/main.log
    
    # Example 5: Console only logging
    LOG_TO_FILE=false
    source bash_logger.sh
    log_info "This only appears in console"
    
    # Example 6: Command tracing across scripts
    # main.sh:
    #!/bin/bash
    source bash_logger.sh
    logger_init "/var/log/debug.log"
    logger_enable_command_trace
    ./subscript.sh  # Command tracing automatically inherited
    
    # subscript.sh:
    #!/bin/bash
    source bash_logger.sh  # Command tracing is automatically enabled
    log_info "Commands in this script are also traced"

EOF
}

################################################################################
# Auto-initialization
################################################################################

# Auto-initialize with default settings if not manually initialized
# This will respect inherited LOG_FILE from parent scripts
logger_init

# Setup command tracing if inherited from parent
_setup_command_trace

# Export functions so they can be used in subshells if needed
export -f _log log_trace log_debug log_info log_warn log_warning log_error log_fatal
export -f logger_set_level logger_get_file logger_version logger_help logger_init
export -f logger_enable_command_trace logger_disable_command_trace _log_command _setup_command_trace

# Log initialization (only if not being sourced for the first time in a pipeline)
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    if [[ -n "$LOG_FILE" ]]; then
        log_trace "Bash Logger v${LOGGER_VERSION} initialized (log file: $LOG_FILE)"
    else
        log_trace "Bash Logger v${LOGGER_VERSION} initialized (console only)"
    fi
fi