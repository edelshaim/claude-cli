#!/usr/bin/env bash
set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
DEFAULT_BASE_DIR="$HOME/DE2025"
BASE_DIR="${BASE_DIR:-$DEFAULT_BASE_DIR}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "$1 is not installed. Please install it first."
        return 1
    fi
    log_info "$1 found: $(command -v $1)"
    return 0
}

check_prerequisites() {
    log_info "Checking prerequisites..."

    local missing=0

    # Check required commands
    for cmd in curl sed python3 pip3; do
        if ! check_command "$cmd"; then
            missing=1
        fi
    done

    # Check Python version
    if command -v python3 &> /dev/null; then
        PYTHON_VERSION=$(python3 --version | awk '{print $2}')
        log_info "Python version: $PYTHON_VERSION"

        # Basic version check (3.8+)
        MAJOR=$(echo "$PYTHON_VERSION" | cut -d. -f1)
        MINOR=$(echo "$PYTHON_VERSION" | cut -d. -f2)
        if [ "$MAJOR" -lt 3 ] || ([ "$MAJOR" -eq 3 ] && [ "$MINOR" -lt 8 ]); then
            log_error "Python 3.8 or higher is required (found $PYTHON_VERSION)"
            missing=1
        fi
    fi

    # Check for Chrome (optional but recommended)
    if command -v google-chrome &> /dev/null || [ -d "/Applications/Google Chrome.app" ]; then
        log_info "Google Chrome found"
    else
        log_warn "Google Chrome not found. You'll need to install it manually."
    fi

    if [ $missing -eq 1 ]; then
        log_error "Some prerequisites are missing. Please install them and try again."
        exit 1
    fi

    log_info "All prerequisites satisfied!"
}

create_directory_structure() {
    log_info "Creating directory structure at $BASE_DIR..."

    mkdir -p "$BASE_DIR"/{scripts,data,logs,chrome-profile}

    log_info "Directory structure created:"
    tree -L 2 "$BASE_DIR" 2>/dev/null || find "$BASE_DIR" -maxdepth 2 -type d
}

setup_python_venv() {
    log_info "Setting up Python virtual environment..."

    if [ -d "$BASE_DIR/.venv" ]; then
        log_warn "Virtual environment already exists at $BASE_DIR/.venv"
        read -p "Do you want to recreate it? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf "$BASE_DIR/.venv"
        else
            log_info "Skipping virtual environment creation"
            return 0
        fi
    fi

    python3 -m venv "$BASE_DIR/.venv"
    log_info "Virtual environment created at $BASE_DIR/.venv"

    # Activate and upgrade pip
    source "$BASE_DIR/.venv/bin/activate"
    log_info "Upgrading pip..."
    pip install --upgrade pip

    # Install dependencies
    if [ -f "$SCRIPT_DIR/requirements.txt" ]; then
        log_info "Installing Python dependencies from requirements.txt..."
        pip install -r "$SCRIPT_DIR/requirements.txt"
        log_info "Dependencies installed successfully!"
    else
        log_warn "requirements.txt not found, skipping dependency installation"
    fi

    deactivate
}

create_script_templates() {
    log_info "Creating Python script templates..."

    # Create launch_chrome_with_cdp.sh
    cat > "$BASE_DIR/scripts/launch_chrome_with_cdp.sh" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail

# Chrome launcher with CDP support
LIST_URL="${1:-https://x.com}"
CDP_PORT="${CDP_PORT:-9222}"
CHROME_PROFILE="${CHROME_PROFILE:-$HOME/DE2025/chrome-profile}"

# Detect Chrome binary
if [ -f "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
    CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
elif command -v google-chrome &> /dev/null; then
    CHROME="google-chrome"
else
    echo "[ERROR] Chrome not found"
    exit 1
fi

echo "[INFO] Launching Chrome with CDP on port $CDP_PORT..."
"$CHROME" \
    --user-data-dir="$CHROME_PROFILE" \
    --remote-debugging-port="$CDP_PORT" \
    --profile-directory="Default" \
    "$LIST_URL" &

echo "[INFO] Chrome launched. PID: $!"
echo "[INFO] Please log in to X.com in the Chrome window"
EOF
    chmod +x "$BASE_DIR/scripts/launch_chrome_with_cdp.sh"

    # Create attach_extract_x_list.py template
    cat > "$BASE_DIR/scripts/attach_extract_x_list.py" << 'EOF'
#!/usr/bin/env python3
"""
X List Tweet Extractor using Chrome DevTools Protocol
"""
import argparse
import json
import logging
import sys
from datetime import datetime
from pathlib import Path

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

def parse_args():
    parser = argparse.ArgumentParser(description='Extract tweets from X list via CDP')
    parser.add_argument('--cdp', required=True, help='CDP endpoint (WS URL or HTTP)')
    parser.add_argument('--target-url', required=True, help='X list URL')
    parser.add_argument('--min-count', type=int, default=120, help='Minimum tweets to extract')
    parser.add_argument('--max-iter', type=int, default=260, help='Maximum scroll iterations')
    parser.add_argument('--out-prefix', required=True, help='Output file prefix')
    return parser.parse_args()

def main():
    args = parse_args()

    logger.info(f"Starting extraction from {args.target_url}")
    logger.info(f"CDP endpoint: {args.cdp}")
    logger.info(f"Target: {args.min_count} tweets, max {args.max_iter} iterations")

    # TODO: Implement CDP connection and extraction logic
    # This is a template - implement your extraction logic here

    # Example output structure
    tweets = []
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")

    # Save as JSONL
    output_jsonl = f"{args.out_prefix}-{timestamp}.jsonl"
    with open(output_jsonl, 'w') as f:
        for tweet in tweets:
            json.dump(tweet, f)
            f.write('\n')

    logger.info(f"Saved {len(tweets)} tweets to {output_jsonl}")

    # Save as JSON
    output_json = f"{args.out_prefix}-{timestamp}.json"
    with open(output_json, 'w') as f:
        json.dump(tweets, f, indent=2)

    logger.info(f"Saved to {output_json}")

if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        logger.error(f"Extraction failed: {e}", exc_info=True)
        sys.exit(1)
EOF
    chmod +x "$BASE_DIR/scripts/attach_extract_x_list.py"

    # Create analyze_tweets.py template
    cat > "$BASE_DIR/scripts/analyze_tweets.py" << 'EOF'
#!/usr/bin/env python3
"""
Tweet Analyzer
"""
import argparse
import json
import logging
import sys
from datetime import datetime
from pathlib import Path

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

def parse_args():
    parser = argparse.ArgumentParser(description='Analyze extracted tweets')
    parser.add_argument('input_file', help='Input tweets file (JSON or JSONL)')
    parser.add_argument('--out-dir', required=True, help='Output directory')
    return parser.parse_args()

def load_tweets(input_file):
    """Load tweets from JSON or JSONL file"""
    tweets = []
    with open(input_file, 'r') as f:
        if input_file.endswith('.jsonl'):
            for line in f:
                tweets.append(json.loads(line))
        else:
            tweets = json.load(f)
    return tweets

def analyze_tweets(tweets):
    """Analyze tweets and generate insights"""
    analysis = {
        'total_tweets': len(tweets),
        'timestamp': datetime.now().isoformat(),
        # TODO: Add more analysis metrics
    }
    return analysis

def generate_report(tweets, analysis, output_dir):
    """Generate markdown report"""
    output_path = Path(output_dir) / 'news_update.md'

    with open(output_path, 'w') as f:
        f.write(f"# Tweet Analysis Report\n\n")
        f.write(f"**Generated**: {analysis['timestamp']}\n\n")
        f.write(f"**Total Tweets**: {analysis['total_tweets']}\n\n")
        f.write("## Summary\n\n")
        # TODO: Add more report sections

    logger.info(f"Report saved to {output_path}")

def main():
    args = parse_args()

    logger.info(f"Loading tweets from {args.input_file}")
    tweets = load_tweets(args.input_file)

    logger.info(f"Analyzing {len(tweets)} tweets")
    analysis = analyze_tweets(tweets)

    logger.info("Generating report")
    generate_report(tweets, analysis, args.out_dir)

if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        logger.error(f"Analysis failed: {e}", exc_info=True)
        sys.exit(1)
EOF
    chmod +x "$BASE_DIR/scripts/analyze_tweets.py"

    log_info "Script templates created in $BASE_DIR/scripts/"
}

create_config_example() {
    log_info "Creating example configuration file..."

    cat > "$SCRIPT_DIR/config.env.example" << 'EOF'
# X List Scraper & Analyzer Configuration

# Base directory for all data and scripts
BASE_DIR="$HOME/DE2025"

# Chrome DevTools Protocol port
CDP_PORT=9222

# Auto-launch Chrome if not running (0=no, 1=yes)
LAUNCH_CHROME=0

# Logging level (DEBUG, INFO, WARN, ERROR)
LOG_LEVEL=INFO

# Default X list URL
DEFAULT_LIST_URL="https://x.com/i/lists/1248688231681372160"

# Extraction parameters
MIN_COUNT=120
MAX_ITER=260

# Chrome profile directory
CHROME_PROFILE="$HOME/DE2025/chrome-profile"
EOF

    log_info "Example config created at $SCRIPT_DIR/config.env.example"
}

show_next_steps() {
    cat << EOF

${GREEN}========================================
Setup Complete!
========================================${NC}

Next steps:

1. Review the configuration (optional):
   ${YELLOW}cp config.env.example config.env
   nano config.env${NC}

2. Launch Chrome with CDP:
   ${YELLOW}$BASE_DIR/scripts/launch_chrome_with_cdp.sh${NC}

3. Log in to X.com in the Chrome window

4. Run the extraction:
   ${YELLOW}./run_extract_and_analyze.sh${NC}

For more information, see README.md

${GREEN}Data location:${NC} $BASE_DIR/data/
${GREEN}Logs location:${NC} $BASE_DIR/logs/
${GREEN}Scripts location:${NC} $BASE_DIR/scripts/

EOF
}

# Main execution
main() {
    log_info "Starting setup for X List Scraper & Analyzer"
    log_info "Base directory: $BASE_DIR"
    echo

    check_prerequisites
    echo

    create_directory_structure
    echo

    setup_python_venv
    echo

    create_script_templates
    echo

    create_config_example
    echo

    show_next_steps
}

main "$@"
