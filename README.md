# Bash Logger

A lightweight, easy-to-use logging library for Bash scripts. `bash_logger.sh` provides structured logging with multiple log levels, optional colorized console output, automatic file rotation, and optional command tracing. It is designed to be sourced from your scripts and to be inherited by subscripts.

## Features

- Multiple log levels: TRACE, DEBUG, INFO, WARN, ERROR, FATAL
- Console and file output (configurable)
- Colorized console output (optional)
- Automatic log file creation and rotation by size
- Sub-scripts automatically inherit the parent's log file
- Optional command tracing (write every executed command to the log)
- Small, dependency-free single-file library

## Quickstart

1. Source the logger in your script:

```bash
source /path/to/bash_logger.sh
```

2. Log messages:

```bash
log_info "Application started"
log_debug "Debug details"
log_warn "This is a warning"
log_error "An error occurred"
```

3. (Optional) Initialize a custom log file:

```bash
logger_init "/var/log/myapp/app.log"
log_info "Logging to custom file"
```

Note: When no custom file is provided, the logger creates a daily directory under `LOG_FILE_ROOT_DIR` (e.g. `/tmp/bash_logger/2025-11-02`) and a timestamped file named like `log_HH-MM-SS.log`.

## Installation

There is no install step — just copy or symlink `bash_logger.sh` into your project and source it from scripts. Example:

```bash
cp bash_logger.sh /usr/local/bin/bash_logger.sh
# in your script
source /usr/local/bin/bash_logger.sh
```

## Configuration

Set these environment variables before sourcing the script (they have sensible defaults):

- `LOG_FILE_ROOT_DIR` — Root directory for logs (default: `/tmp/bash_logger`)
- `LOG_FILE_MAX_SIZE_KB` — Max size in KB before rotation (default: `10240` = 10 MB)
- `LOG_LEVEL` — Minimum log level to output (default: `INFO`)
- `LOG_TO_CONSOLE` — `true`/`false`, enable console output (default: `true`)
- `LOG_TO_FILE` — `true`/`false`, enable file output (default: `true`)
- `LOG_COLORS` — `true`/`false`, colorize console output (default: `true`)
- `LOG_SHOW_CALLER` — `true`/`false`, show script name and line number (default: `true`)
- `LOG_DATE_FORMAT` — `strftime`-style format for timestamps (default: `%Y-%m-%d %H:%M:%S`)
- `LOG_COMMAND_TRACE` — `true`/`false`, command tracing (default: `false`)

Example (set before sourcing):

```bash
export LOG_LEVEL=DEBUG
export LOG_FILE_ROOT_DIR=/var/log/myapp
source /path/to/bash_logger.sh
```

If you set `LOG_COMMAND_TRACE=true` before sourcing, command tracing will be enabled immediately and this setting is exported so it can be inherited by subscripts that source the logger.

## Main functions

- `logger_init [path]` — Initialize logger; optional custom log file path.
- `logger_set_level LEVEL` — Change active log level at runtime (e.g., `DEBUG`, `INFO`).
- `logger_enable_command_trace` / `logger_disable_command_trace` — Turn command tracing on or off.
- `logger_get_file` — Print the current log file path.
- `logger_version` — Print logger version.
- `logger_help` — Print built-in help text.

Note: The script exports several helper functions (for example `_log_command` and `_setup_command_trace`) so they can be used in subshells if needed. Also, calling `logger_enable_command_trace` will export the `LOG_COMMAND_TRACE` variable and set a DEBUG trap; subscripts that source `bash_logger.sh` will re-enable tracing automatically if `LOG_COMMAND_TRACE` is `true`.

Convenience log calls:

- `log_trace "..."`
- `log_debug "..."`
- `log_info "..."`
- `log_warn "..."` (alias: `log_warning`)
- `log_error "..."`
- `log_fatal "..."`

All log functions respect `LOG_LEVEL` and will only emit messages at or above the configured level.

## Examples

- Basic (console + auto file):

```bash
source bash_logger.sh
log_info "App started"
```

- Custom file and DEBUG level:

```bash
export LOG_LEVEL=DEBUG
logger_init "/var/log/myapp/app.log"
log_debug "Detailed debug"
```

- Enable command tracing (every executed command logged):

```bash
source bash_logger.sh
logger_init "/tmp/myapp.log"
logger_enable_command_trace
# subsequent commands will be recorded to the log file
```

## Log rotation

When the active log file reaches `LOG_FILE_MAX_SIZE_KB` kilobytes, it is moved to a timestamped `.bak` file and a new file is started. Rotation messages are written at INFO level.

## Sub-scripts inheritance

If you call another script from a script that has initialized the logger, sub-scripts that `source` `bash_logger.sh` will inherit the `LOG_FILE` environment variable and append to the same log file. This makes it easy to collect a single consolidated log for a multi-script workflow.

Command tracing inheritance: if command tracing is enabled (either by calling `logger_enable_command_trace` or by setting `LOG_COMMAND_TRACE=true` before sourcing), subscripts that source `bash_logger.sh` will automatically re-enable the tracing trap via an internal `_setup_command_trace` helper. This ensures command tracing continues across script boundaries.

## Development / Contributing

Small, focused changes and bug fixes are welcome. Please open issues or PRs explaining the use case and include tests or examples where helpful.

## License

This project does not include a license file in the repository by default. Add a `LICENSE` file to indicate terms for reuse.

## Contact

File issues or feature requests in the project's issue tracker.

