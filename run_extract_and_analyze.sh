#!/usr/bin/env bash
set -euo pipefail

# X List Scraper & Analyzer
# Usage:
#   run_extract_and_analyze.sh [X_URL] [MIN_COUNT] [MAX_ITER]
# Env:
#   LAUNCH_CHROME=1  # auto-launch Chrome with CDP if not reachable
#   BASE_DIR         # override default base directory
#   LOG_LEVEL        # DEBUG, INFO, WARN, ERROR (default: INFO)

# ============================================================================
# Configuration
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_BASE_DIR="$HOME/DE2025"
BASE_DIR="${BASE_DIR:-$DEFAULT_BASE_DIR}"
VENV="$BASE_DIR/.venv"
CDP_PORT="${CDP_PORT:-9222}"
CDP_HTTP="http://localhost:$CDP_PORT"
CDP_ENDPOINT="$CDP_HTTP"
LOG_LEVEL="${LOG_LEVEL:-INFO}"
LOG_FILE="$BASE_DIR/logs/extract_$(date +%Y%m%d_%H%M%S).log"

# Default values
DEFAULT_LIST_URL="https://x.com/i/lists/1248688231681372160"
LIST_URL="${1:-$DEFAULT_LIST_URL}"
MIN_COUNT="${2:-120}"
MAX_ITER="${3:-260}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============================================================================
# Logging Functions
# ============================================================================

log_debug() {
    [[ "$LOG_LEVEL" == "DEBUG" ]] && echo -e "${BLUE}[DEBUG]${NC} $1" | tee -a "$LOG_FILE"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE" >&2
}

# ============================================================================
# Cleanup Handler
# ============================================================================

cleanup() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        log_error "Script interrupted or failed with exit code $exit_code"
        log_info "Check logs at: $LOG_FILE"
    fi
    # Add any cleanup tasks here (close connections, remove temp files, etc.)
}

trap cleanup EXIT
trap 'exit 130' INT  # Handle Ctrl+C gracefully
trap 'exit 143' TERM # Handle termination

# ============================================================================
# Validation Functions
# ============================================================================

validate_url() {
    local url="$1"

    # Check if URL is not empty
    if [[ -z "$url" ]]; then
        log_error "URL cannot be empty"
        return 1
    fi

    # Validate URL format
    if [[ ! "$url" =~ ^https?:// ]]; then
        log_error "URL must start with http:// or https://"
        return 1
    fi

    # Whitelist validation - must be from x.com or twitter.com
    if [[ ! "$url" =~ ^https?://(www\.)?(x\.com|twitter\.com) ]]; then
        log_error "URL must be from x.com or twitter.com domain"
        log_error "Got: $url"
        return 1
    fi

    # Check for potential command injection characters
    if [[ "$url" =~ [\;\&\|\`\$\(\)] ]]; then
        log_error "URL contains invalid characters"
        return 1
    fi

    return 0
}

validate_numeric() {
    local value="$1"
    local name="$2"
    local min="${3:-0}"
    local max="${4:-999999}"

    if ! [[ "$value" =~ ^[0-9]+$ ]]; then
        log_error "$name must be a positive integer (got: $value)"
        return 1
    fi

    if [ "$value" -lt "$min" ] || [ "$value" -gt "$max" ]; then
        log_error "$name must be between $min and $max (got: $value)"
        return 1
    fi

    return 0
}

check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check if virtual environment exists
    if [ ! -d "$VENV" ]; then
        log_error "Virtual environment not found at $VENV"
        log_error "Please run setup.sh first:"
        log_error "  ./setup.sh"
        return 1
    fi

    # Check if Python scripts exist
    local scripts=(
        "$BASE_DIR/scripts/attach_extract_x_list.py"
        "$BASE_DIR/scripts/analyze_tweets.py"
    )

    for script in "${scripts[@]}"; do
        if [ ! -f "$script" ]; then
            log_error "Required script not found: $script"
            log_error "Please run setup.sh first"
            return 1
        fi
    done

    # Check if curl is available
    if ! command -v curl &> /dev/null; then
        log_error "curl is required but not installed"
        return 1
    fi

    log_debug "All prerequisites satisfied"
    return 0
}

# ============================================================================
# Main Functions
# ============================================================================

validate_inputs() {
    log_info "Validating inputs..."

    # Validate URL
    if ! validate_url "$LIST_URL"; then
        exit 1
    fi

    # Validate numeric parameters
    if ! validate_numeric "$MIN_COUNT" "MIN_COUNT" 1 10000; then
        exit 1
    fi

    if ! validate_numeric "$MAX_ITER" "MAX_ITER" 1 10000; then
        exit 1
    fi

    log_debug "Input validation passed"
}

setup_environment() {
    log_info "Setting up environment..."

    # Create necessary directories
    mkdir -p "$BASE_DIR"/{data,logs}

    # Ensure log file exists
    touch "$LOG_FILE"

    log_debug "Environment setup complete"
}

check_chrome_cdp() {
    log_info "Checking Chrome DevTools Protocol availability..."

    # Check if CDP is reachable
    if ! curl -fsS --max-time 5 "$CDP_HTTP/json/version" >/dev/null 2>&1; then
        if [[ "${LAUNCH_CHROME:-0}" == "1" ]]; then
            log_warn "CDP not reachable; attempting to launch Chrome..."
            launch_chrome
        else
            log_error "Chrome DevTools is not reachable at $CDP_ENDPOINT"
            log_error ""
            log_error "Solutions:"
            log_error "  1. Set LAUNCH_CHROME=1 to auto-launch Chrome"
            log_error "  2. Manually launch Chrome with remote debugging:"
            log_error ""
            log_error "     macOS:"
            log_error "       /Applications/Google\\ Chrome.app/Contents/MacOS/Google\\ Chrome \\"
            log_error "         --user-data-dir=\"\$HOME/DE2025/chrome-profile\" \\"
            log_error "         --remote-debugging-port=$CDP_PORT \\"
            log_error "         --profile-directory=\"Default\" \\"
            log_error "         \"https://x.com\""
            log_error ""
            log_error "     Linux:"
            log_error "       google-chrome \\"
            log_error "         --user-data-dir=\"\$HOME/DE2025/chrome-profile\" \\"
            log_error "         --remote-debugging-port=$CDP_PORT \\"
            log_error "         --profile-directory=\"Default\" \\"
            log_error "         \"https://x.com\""
            return 1
        fi
    fi

    # Discover WebSocket endpoint
    local ws_url
    ws_url=$(curl -fsS "$CDP_HTTP/json/version" | grep -o '"webSocketDebuggerUrl":"[^"]*"' | cut -d'"' -f4 || true)
    if [ -n "$ws_url" ]; then
        CDP_ENDPOINT="$ws_url"
        log_debug "WebSocket endpoint: $CDP_ENDPOINT"
    fi

    log_info "CDP is available at $CDP_ENDPOINT"
    return 0
}

launch_chrome() {
    local chrome_script="$BASE_DIR/scripts/launch_chrome_with_cdp.sh"

    if [ ! -f "$chrome_script" ]; then
        log_error "Chrome launcher script not found: $chrome_script"
        return 1
    fi

    log_info "Launching Chrome..."
    bash "$chrome_script" "$LIST_URL"

    # Wait for Chrome to be ready
    local max_wait=30
    local waited=0
    while [ $waited -lt $max_wait ]; do
        if curl -fsS --max-time 2 "$CDP_HTTP/json/version" >/dev/null 2>&1; then
            log_info "Chrome is ready"
            return 0
        fi
        sleep 2
        waited=$((waited + 2))
        log_debug "Waiting for Chrome... ($waited/$max_wait seconds)"
    done

    log_error "Chrome failed to start within $max_wait seconds"
    return 1
}

derive_output_slug() {
    # Extract list ID from URL
    local list_id
    list_id=$(echo "$LIST_URL" | sed -E 's#.*/i/lists/([0-9]+).*#\1#' || true)

    if [[ -n "$list_id" && "$list_id" != "$LIST_URL" ]]; then
        echo "list-$list_id"
    else
        # Sanitize URL for use as filename
        echo "timeline-$(echo "$LIST_URL" | tr '/:?=&' '_' | sed -E 's/[^A-Za-z0-9_-]+/_/g' | cut -c1-50)"
    fi
}

extract_tweets() {
    local slug="$1"
    local out_base="$BASE_DIR/data/$slug"
    mkdir -p "$out_base"

    log_info "Extracting tweets from: $LIST_URL"
    log_info "Output directory: $out_base"
    log_info "Parameters: min_count=$MIN_COUNT, max_iter=$MAX_ITER"

    # Activate virtual environment
    source "$VENV/bin/activate"

    # Run extraction script with proper error handling
    if ! python "$BASE_DIR/scripts/attach_extract_x_list.py" \
        --cdp "$CDP_ENDPOINT" \
        --target-url "$LIST_URL" \
        --min-count "$MIN_COUNT" \
        --max-iter "$MAX_ITER" \
        --out-prefix "$out_base/tweets"; then

        log_error "Tweet extraction failed"
        log_error "Check the log file for details: $LOG_FILE"
        deactivate
        return 1
    fi

    deactivate
    log_info "Tweet extraction completed successfully"
    echo "$out_base"
}

analyze_tweets() {
    local out_base="$1"

    # Find the latest tweets file
    local latest_jsonl latest_json input_file
    latest_jsonl=$(find "$out_base" -name "tweets-*.jsonl" -type f -print0 2>/dev/null | xargs -0 ls -t 2>/dev/null | head -n1 || true)
    latest_json=$(find "$out_base" -name "tweets-*.json" -type f -print0 2>/dev/null | xargs -0 ls -t 2>/dev/null | head -n1 || true)
    input_file="${latest_jsonl:-$latest_json}"

    if [[ -z "$input_file" ]]; then
        log_error "No tweets file found in $out_base"
        return 1
    fi

    log_info "Analyzing tweets from: $input_file"

    # Activate virtual environment
    source "$VENV/bin/activate"

    # Run analysis script
    if ! python "$BASE_DIR/scripts/analyze_tweets.py" "$input_file" --out-dir "$out_base"; then
        log_error "Tweet analysis failed"
        log_error "Check the log file for details: $LOG_FILE"
        deactivate
        return 1
    fi

    deactivate
    log_info "Tweet analysis completed successfully"

    # Show output location
    local report="$out_base/news_update.md"
    if [ -f "$report" ]; then
        log_info "Report generated: $report"
    fi
}

# ============================================================================
# Main Execution
# ============================================================================

main() {
    # Setup environment first (creates logs directory)
    mkdir -p "$BASE_DIR"/{data,logs}

    log_info "========================================="
    log_info "X List Scraper & Analyzer"
    log_info "========================================="
    log_info "Started at: $(date)"
    log_info "Log file: $LOG_FILE"
    echo

    # Input validation
    validate_inputs
    check_prerequisites || exit 1

    # Check Chrome CDP
    check_chrome_cdp || exit 1
    echo

    # Derive output slug
    local slug
    slug=$(derive_output_slug)
    log_debug "Output slug: $slug"

    # Extract tweets
    local out_base
    out_base=$(extract_tweets "$slug") || exit 2
    echo

    # Analyze tweets
    analyze_tweets "$out_base" || exit 3
    echo

    log_info "========================================="
    log_info "All tasks completed successfully!"
    log_info "========================================="
    log_info "Output location: $out_base"
    log_info "Completed at: $(date)"
}

# Load configuration file if it exists
if [ -f "$SCRIPT_DIR/config.env" ]; then
    log_debug "Loading configuration from config.env"
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/config.env"
fi

# Run main function
main "$@"
