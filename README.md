# Atf-AttAck_XSSiff - XSS Testing Suite

A comprehensive script to detect and exploits XSS & Blind-XSS vulnerabilities easily with Crawling, checking, filtering options & URL-Encoding features for payloads.


## Features

### Modern Interface
- **Color-coded output** for better readability
- **Progress indicators** for long-running operations
- **Detailed logging** with timestamps
- **Error handling** with clear messages

### Smart Testing
- **Optional gf xss filtering** for focused or comprehensive testing
- **Parameter deduplication** prevents redundant testing
- **Domain filtering** keeps testing focused
- **URL validation** ensures quality input
- **Canonical domain resolution** handles redirects
- **URL encoding** for custom payloads (1x, 2x, 3x levels)

### Automation Support
- **Flush mode** for CI/CD integration (automatically enables gf filtering)
- **File input** for batch processing
- **Custom payloads** for specialized testing
- **Callback URLs** for blind XSS detection

### Comprehensive Coverage
- **Multiple crawling sources** (GAU, Katana, Wayback, Hakrawler)
- **Subdomain enumeration** (xss_autom8.sh)
- **Flexible URL filtering** - choose between gf pattern matching or test all URLs
- **Advanced XSS testing** with dalfox and WAF evasion techniques

## Scripts

### `xssiff.sh`
**Full XSS testing with subdomain enumeration**
- Discovers subdomains using subfinder and chaos-client
- Crawls all discovered subdomains for URLs
- Performs comprehensive XSS testing across the entire attack surface
- Ideal for complete domain assessment

### `xssiff_no-sub.sh`
**Focused XSS testing without subdomain enumeration**
- Tests only the specified domain
- Faster execution for targeted testing
- Perfect for single domain assessment or when subdomains are already known

Both scripts share the same modern interface and feature set, differing only in scope.

## Installation

### Automatic Installation
Both scripts include automatic dependency installation:
```bash
# Make scripts executable
chmod +x xssiff.sh xssiff_no-sub.sh

# Run with automatic installation
./xssiff.sh example.com
```

### Manual Installation
Required tools will be installed automatically, but you can install them manually:
```bash
# Core tools
go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go install github.com/projectdiscovery/chaos-client/cmd/chaos@latest
go install github.com/lc/gau/v2/cmd/gau@latest
go install github.com/projectdiscovery/katana/cmd/katana@latest
go install github.com/projectdiscovery/httpx/cmd/httpx@latest
go install github.com/hakluke/hakrawler@latest
go install github.com/hahwul/dalfox/v2@latest
go install github.com/tomnomnom/waybackurls@latest

# Additional tools
pip3 install gf-patterns
```

## Usage

### Basic Usage
```bash
# Full testing with subdomain enumeration
./xssiff.sh example.com

# Focused testing without subdomains
./xssiff_no-sub.sh example.com
```

### File Input Mode
```bash
# Test URLs from existing file
./xssiff.sh -f urls.txt
./xssiff_no-sub.sh -f urls.txt
```

### Advanced Usage
```bash
# With custom callback URL for blind XSS
./xssiff.sh example.com --callback-url https://burp-collaborator.net/unique-id

# With custom payloads
./xssiff.sh example.com -cp /path/to/custom_payloads.txt

# Automation mode (no user interaction)
./xssiff.sh example.com --flush

# Combined options
./xssiff.sh example.com --callback-url https://callback.com -cp payloads.txt --flush
```

## URL Encoding Feature

The `--encode` option provides advanced payload obfuscation for WAF bypass:

### Encoding Levels:
- **Level 1** (`--encode 1`): Single URL encoding - basic bypass technique
- **Level 2** (`--encode 2`): Double URL encoding - bypasses many WAFs  
- **Level 3** (`--encode 3`): Triple URL encoding - advanced evasion technique

### Encoding Examples:
```bash
Original:  <script>alert(1)</script>
Level 1:   %3Cscript%3Ealert%281%29%3C%2Fscript%3E
Level 2:   %253Cscript%253Ealert%25281%2529%253C%252Fscript%253E
Level 3:   %25253Cscript%25253Ealert%2525281%252529%25253C%25252Fscript%25253E
```

## Options

| Option | Short | Description | Example |
|--------|-------|-------------|---------|
| `--callback-url` | - | Callback URL for blind XSS detection | `--callback-url https://burp-collaborator.net/id` |
| `--custom-payloads` | `-cp` | Path to custom payload file | `-cp /path/to/payloads.txt` |
| `--encode` | - | URL encode custom payloads (1-3 levels) | `--encode 2` |
| `--file` | `-f` | Use existing URL file (skip crawling) | `-f urls.txt` |
| `--flush` | - | Automation mode (no interaction) | `--flush` |
| `--help` | `-h` | Display help message | `--help` |


## Examples

### Example 1: Basic Domain Testing
```bash
./xssiff.sh example.com
```
**Output:** Complete XSS testing with subdomain discovery

### Example 2: Targeted Testing with Custom Payloads
```bash
./xssiff_no-sub.sh example.com -cp custom_xss_payloads.txt
```
**Output:** Focused testing with specialized payloads

### Example 3: Blind XSS Testing
```bash
./xssiff.sh example.com --callback-url https://your-collaborator.com/unique-id
```
**Output:** Testing with out-of-band XSS detection

### Example 4: File-based Testing
```bash
./xssiff_no-sub.sh -f existing_urls.txt --flush
```
**Output:** Automated testing of pre-collected URLs

### Example 5: Complete Automation
```bash
./xssiff.sh example.com --callback-url https://callback.com -cp payloads.txt --flush
```

### Example 6: URL Encoded Payloads
```bash
./xssiff_no-sub.sh -cp payloads.txt --encode 2 example.com
```
**Output:** XSS testing with double URL encoded custom payloads

### Example 7: Advanced WAF Bypass Testing
```bash
./xssiff.sh example.com -cp advanced_payloads.txt --encode 3 --callback-url https://burp-collaborator.net/unique-id --flush
```
**Output:** Fully automated testing with triple URL encoded payloads and blind XSS detectionarios.

## Output Structure

```
results/
└── [domain]/
    ├── subdomains.txt          # Discovered subdomains (xssiff.sh only)
    ├── activesubs.txt          # Active subdomains (xssiff.sh only)  
    ├── gau_results.txt         # URLs from GAU
    ├── katana_results.txt      # URLs from Katana
    ├── wayback_results.txt     # URLs from Wayback Machine
    ├── hakrawler_results.txt   # URLs from Hakrawler
    ├── combined_results.txt    # All URLs combined
    ├── filtered_urls.txt       # Domain-filtered URLs
    ├── live_urls.txt           # Active URLs after deduplication
    ├── xss_ready.txt          # XSS candidate URLs
    └── Vulnerable_XSS.txt     # XSS vulnerability results
```

## Dependencies

### Core Tools
- **subfinder** - Subdomain discovery (xssiff.sh only)
- **chaos-client** - Chaos subdomain data (xssiff.sh only)
- **gau** - GetAllUrls from multiple sources
- **katana** - Web crawler
- **httpx** - HTTP toolkit
- **hakrawler** - Web crawler
- **dalfox** - XSS scanner
- **waybackurls** - Wayback Machine URLs

### System Requirements
- **Bash 4.0+**
- **Go 1.19+** (for Go tools)
- **Python 3.6+** (for gf-patterns)
- **curl** (for canonical domain resolution)
- **Internet connection** (for crawling and API access)

## Features

### Smart Testing
- **Parameter deduplication** prevents redundant testing
- **Domain filtering** keeps testing focused
- **URL validation** ensures quality input
- **Canonical domain resolution** handles redirects

### Automation Support
- **Flush mode** for CI/CD integration
- **File input** for batch processing
- **Custom payloads** for specialized testing
- **Callback URLs** for blind XSS detection

### Comprehensive Coverage
- **Multiple crawling sources** (GAU, Katana, Wayback, Hakrawler)
- **Subdomain enumeration** (xssiff.sh)
- **Pattern matching** with gf for XSS candidates
- **Advanced XSS testing** with dalfox

### Security

- **Rate limiting** is implemented to avoid overwhelming targets
- **User-Agent rotation** helps avoid detection
- **WAF evasion** techniques are included
- **Responsible disclosure** should be followed for any findings

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is part of the Atf-AttAck security testing suite. Use responsibly and only on systems you own or have explicit permission to test.

## Disclaimer

These tools are for educational and authorized security testing purposes only. Users are responsible for complying with applicable laws and regulations. Unauthorized use of these tools against systems you do not own is illegal and unethical.

---

**Created by:** 4rt3f4kt  
**Version:** 2.0  
**Last Updated:** October 2025