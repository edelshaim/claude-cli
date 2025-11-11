# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Comprehensive README.md with installation and usage instructions
- Setup script (`setup.sh`) for automated environment configuration
- `.gitignore` for proper repository hygiene
- `requirements.txt` with Python dependencies
- Configuration example file (`config.env.example`)
- MIT License
- Python script templates for extraction and analysis
- Security improvements and input validation
- Logging and error handling enhancements
- Flexible configuration via environment variables
- Cleanup handlers for graceful shutdown

### Changed
- Enhanced `run_extract_and_analyze.sh` with security fixes
- Improved error messages with actionable hints
- Better directory structure and organization

### Security
- Added URL validation to prevent command injection
- Input sanitization for user-provided parameters
- Path traversal protection

## [0.1.0] - 2025-11-11

### Added
- Initial release
- Basic tweet extraction script
- Chrome DevTools Protocol integration
- Tweet analysis functionality

[Unreleased]: https://github.com/yourusername/yourrepo/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/yourusername/yourrepo/releases/tag/v0.1.0
