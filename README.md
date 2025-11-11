# X List Scraper & Analyzer

A robust automation tool for extracting and analyzing tweets from X (Twitter) lists using Chrome DevTools Protocol.

## Overview

This tool automates the process of:
1. Connecting to a Chrome browser via DevTools Protocol (CDP)
2. Extracting tweets from X.com lists
3. Analyzing the extracted data
4. Generating comprehensive reports

## Features

- Automated tweet extraction from X lists
- Chrome DevTools Protocol integration
- Configurable extraction parameters
- Automatic Chrome session management
- Data persistence and analysis
- Error handling and recovery
- Comprehensive logging

## Prerequisites

### System Requirements

- **Operating System**: macOS (Linux support with path modifications)
- **Browser**: Google Chrome (latest version recommended)
- **Shell**: Bash 4.0+
- **Python**: 3.8 or higher
- **Network**: Internet connection

### Required Tools

- `curl` - for HTTP requests
- `sed` - for text processing
- `python3` - for data extraction and analysis

## Installation

### 1. Clone the Repository

```bash
git clone <repository-url>
cd claude-cli
```

### 2. Run the Setup Script

```bash
./setup.sh
```

This will:
- Create the required directory structure
- Set up a Python virtual environment
- Install Python dependencies
- Validate system requirements

### 3. Configure (Optional)

Copy and customize the configuration file:

```bash
cp config.env.example config.env
# Edit config.env with your preferences
```

## Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `BASE_DIR` | Base directory for data and scripts | `$HOME/DE2025` |
| `CDP_PORT` | Chrome DevTools Protocol port | `9222` |
| `LAUNCH_CHROME` | Auto-launch Chrome if not running | `0` |
| `LOG_LEVEL` | Logging verbosity (INFO, DEBUG, ERROR) | `INFO` |

### Command-Line Arguments

```bash
./run_extract_and_analyze.sh [X_URL] [MIN_COUNT] [MAX_ITER]
```

**Arguments:**
- `X_URL` - X.com list URL (default: https://x.com/i/lists/1248688231681372160)
- `MIN_COUNT` - Minimum number of tweets to extract (default: 120)
- `MAX_ITER` - Maximum iterations for scrolling (default: 260)

## Usage

### Basic Usage

Extract and analyze tweets from the default list:

```bash
./run_extract_and_analyze.sh
```

### Custom List URL

Extract from a specific list:

```bash
./run_extract_and_analyze.sh "https://x.com/i/lists/YOUR_LIST_ID"
```

### With Custom Parameters

```bash
./run_extract_and_analyze.sh "https://x.com/i/lists/123456" 200 300
```

### Auto-Launch Chrome

If Chrome isn't running with CDP enabled:

```bash
LAUNCH_CHROME=1 ./run_extract_and_analyze.sh
```

### Load Configuration from File

```bash
source config.env
./run_extract_and_analyze.sh
```

## Manual Chrome Setup

If you prefer to launch Chrome manually:

```bash
# macOS
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --user-data-dir="$HOME/DE2025/chrome-profile" \
  --remote-debugging-port=9222 \
  --profile-directory="Default" \
  "https://x.com/i/lists/YOUR_LIST_ID"

# Linux
google-chrome \
  --user-data-dir="$HOME/DE2025/chrome-profile" \
  --remote-debugging-port=9222 \
  --profile-directory="Default" \
  "https://x.com/i/lists/YOUR_LIST_ID"
```

**Important**: Log in to X.com in the Chrome window before running the extraction script.

## Output

The tool generates the following outputs in `$BASE_DIR/data/list-[LIST_ID]/`:

- `tweets-[timestamp].jsonl` - Extracted tweets in JSON Lines format
- `tweets-[timestamp].json` - Extracted tweets in JSON format
- `news_update.md` - Analyzed report with insights and summaries
- `analysis-[timestamp].json` - Detailed analysis data

## Directory Structure

```
$HOME/DE2025/
├── scripts/
│   ├── launch_chrome_with_cdp.sh    # Chrome launcher
│   ├── attach_extract_x_list.py     # Tweet extractor
│   └── analyze_tweets.py            # Tweet analyzer
├── data/
│   └── list-[ID]/                   # Output per list
│       ├── tweets-*.jsonl
│       └── news_update.md
├── logs/                             # Application logs
├── chrome-profile/                   # Chrome user data
└── .venv/                           # Python virtual environment
```

## Troubleshooting

### Chrome DevTools Not Reachable

**Error**: `Chrome DevTools is not reachable at http://localhost:9222`

**Solutions**:
1. Set `LAUNCH_CHROME=1` to auto-launch Chrome
2. Manually launch Chrome with `--remote-debugging-port=9222`
3. Check if another process is using port 9222: `lsof -i :9222`

### Extraction Failed

**Error**: `Extraction failed`

**Solutions**:
1. Ensure you're logged into X.com in the Chrome window
2. Check network connectivity
3. Verify the list URL is correct and accessible
4. Review logs in `$BASE_DIR/logs/`

### Virtual Environment Not Found

**Error**: Virtual environment doesn't exist

**Solutions**:
1. Run the setup script: `./setup.sh`
2. Manually create venv: `python3 -m venv $HOME/DE2025/.venv`
3. Install dependencies: `source $HOME/DE2025/.venv/bin/activate && pip install -r requirements.txt`

### Python Script Not Found

**Error**: Python scripts are missing

**Solutions**:
1. Ensure scripts are in `$BASE_DIR/scripts/`
2. Run setup script to create templates
3. Check file permissions: `chmod +x $BASE_DIR/scripts/*.py`

## Development

### Project Structure

```
claude-cli/
├── run_extract_and_analyze.sh   # Main orchestration script
├── setup.sh                      # Installation and setup
├── requirements.txt              # Python dependencies
├── config.env.example           # Example configuration
├── README.md                     # This file
├── CHANGELOG.md                 # Version history
└── LICENSE                      # License information
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

### Running Tests

```bash
# Test CDP connectivity
curl -s http://localhost:9222/json/version

# Dry run (if implemented)
DRY_RUN=1 ./run_extract_and_analyze.sh
```

## Security Considerations

- Never commit credentials or authentication tokens
- The tool uses your authenticated Chrome session
- Data is stored locally in `$BASE_DIR/data/`
- Review extracted data before sharing
- Keep Chrome and Python dependencies updated

## Limitations

- Requires manual login to X.com
- Rate limited by X.com API/UI
- Dependent on X.com DOM structure
- macOS-optimized (requires path adjustments for other OS)

## License

See [LICENSE](LICENSE) file for details.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history.

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Check existing issues for solutions
- Review logs in `$BASE_DIR/logs/`

## Acknowledgments

Built with:
- Chrome DevTools Protocol
- Python for data processing
- Bash for automation
