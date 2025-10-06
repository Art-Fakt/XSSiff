#!/bin/bash

# ANSI color codes
RED='\033[91m'
GREEN='\033[92m'
BLUE='\033[94m'
YELLOW='\033[93m'
CYAN='\033[96m'
RESET='\033[0m'

# ASCII art banner
echo -e "${RED}"
cat << "EOF"

#     #  #####   #####         #     ########   ########
 #   #  #     # #     #             #         #
  # #   #       #              #    #         #
   #     #####   #####  #####  #    ######    ######
  # #         #       #        #    #         #
 #   #  #     # #     #        #    #         #  
#     #  #####   #####         #    #         #

                                            by 4rt3F4kt
EOF
echo -e "${RESET}"

# Utility functions
log_info() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')] [INFO] $1${RESET}"
}

log_error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] [ERROR] $1${RESET}"
}

log_success() {
    echo -e "${CYAN}[$(date '+%H:%M:%S')] [✓] $1${RESET}"
}

log_warning() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] [WARN] $1${RESET}"
}

# Function to resolve redirects and get canonical domain
resolve_canonical_domain() {
    local domain="$1"
    log_info "Resolving canonical domain for: $domain"
    
    # Try both http and https to find the final redirect destination
    local canonical_domain=""
    for protocol in "https" "http"; do
        local final_url=$(curl -sL -o /dev/null -w "%{url_effective}" "${protocol}://${domain}" 2>/dev/null | head -1)
        if [ ! -z "$final_url" ] && [[ "$final_url" =~ ^https?:// ]]; then
            canonical_domain=$(echo "$final_url" | sed -E 's|^https?://([^/]+).*|\1|')
            log_info "Found canonical domain: $canonical_domain (via $protocol)"
            break
        fi
    done
    
    # If no redirect found, use original domain
    if [ -z "$canonical_domain" ]; then
        canonical_domain="$domain"
        log_info "No redirect found, using original domain: $canonical_domain"
    fi
    
    echo "$canonical_domain"
}

# Function to URL encode payloads
url_encode_payload() {
    local input="$1"
    local times="$2"
    local result="$input"
    
    for ((i=1; i<=times; i++)); do
        # URL encode using Python
        result=$(python3 -c "import urllib.parse; print(urllib.parse.quote('${result}', safe=''))")
    done
    
    echo "$result"
}

# Function to create encoded payload file
create_encoded_payloads() {
    local source_file="$1"
    local encoding_times="$2"
    local output_file="$3"
    
    log_info "Creating ${encoding_times}x URL encoded payload file from $source_file"
    
    # Clear output file
    > "$output_file"
    
    # Read each payload and encode it
    while IFS= read -r payload; do
        # Skip empty lines and comments
        if [[ -z "$payload" ]] || [[ "$payload" =~ ^[[:space:]]*# ]]; then
            echo "$payload" >> "$output_file"
            continue
        fi
        
        # Encode the payload
        encoded_payload=$(url_encode_payload "$payload" "$encoding_times")
        echo "$encoded_payload" >> "$output_file"
    done < "$source_file"
    
    local payload_count=$(grep -v '^[[:space:]]*$' "$output_file" | grep -v '^[[:space:]]*#' | wc -l)
    log_success "Created encoded payload file with $payload_count payloads (${encoding_times}x URL encoded)"
}

# Function to check if a command exists
function command_exists {
    command -v "$1" >/dev/null 2>&1
}

# Function to install a Go tool if not present
function install_go_tool {
    local tool_name=$1
    local install_cmd=$2
    if ! command_exists $tool_name; then
        log_info "Installing $tool_name..."
        eval $install_cmd
        if [ $? -ne 0 ]; then
            log_error "Failed to install $tool_name. Please check your Go installation and path."
            exit 1
        fi
        log_success "$tool_name installed successfully."
    fi
}

# Function to install a Python package if not present
function install_python_tool {
    local tool_name=$1
    local install_cmd=$2
    if ! command_exists $tool_name; then
        log_info "Installing $tool_name..."
        eval $install_cmd
        if [ $? -ne 0 ]; then
            log_error "Failed to install $tool_name. Please check your Python installation and pip configuration."
            exit 1
        fi
        log_success "$tool_name installed successfully."
    fi
}

# Function to install a general tool if not present
function install_tool {
    local tool_name=$1
    local install_cmd=$2
    if ! command_exists $tool_name; then
        log_info "Installing $tool_name..."
        eval $install_cmd
        if [ $? -ne 0 ]; then
            log_error "Failed to install $tool_name."
            exit 1
        fi
        log_success "$tool_name installed successfully."
    fi
}

# Install required Go tools if not already installed
install_go_tool "waybackurls" "go install github.com/tomnomnom/waybackurls@latest"
install_go_tool "gau" "go install github.com/lc/gau/v2/cmd/gau@latest"
install_go_tool "anew" "go install github.com/tomnomnom/anew@latest"
install_go_tool "subfinder" "go install github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"
install_go_tool "httpx" "go install github.com/projectdiscovery/httpx/cmd/httpx@latest"
install_go_tool "gospider" "go install github.com/jaeles-project/gospider@latest"
install_go_tool "hakrawler" "go install github.com/hakluke/hakrawler@latest"
install_go_tool "katana" "go install github.com/projectdiscovery/katana/cmd/katana@latest"
install_go_tool "dalfox" "go install github.com/hahwul/dalfox/v2@latest"
install_go_tool "chaos-client" "go install github.com/projectdiscovery/chaos/cmd/chaos@latest"

# Install Python-based tools if not already installed
install_python_tool "uro" "pip3 install uro"

# Install gf if not already installed
install_tool "gf" "go install github.com/tomnomnom/gf@latest && cp -r $GOPATH/src/github.com/tomnomnom/gf/examples ~/.gf"

# Check all required tools after defining functions
log_success "All required tools are verified."

# Variables for command line options
url_file=""
skip_crawling=false
flush_mode=false
callback_url=""
custom_payload_path=""
encoding_level=0
encoded_payload_path=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--file)
            url_file="$2"
            skip_crawling=true
            shift 2
            ;;
        --flush)
            flush_mode=true
            log_info "Flush mode enabled - will use automatic defaults for interactive questions"
            shift
            ;;
        --callback-url)
            if [ -z "$2" ]; then
                log_error "Option --callback-url requires a URL"
                exit 1
            fi
            callback_url="$2"
            log_info "Using callback URL: $callback_url"
            shift 2
            ;;
        -cp|--custom-payloads)
            if [ -z "$2" ]; then
                log_error "Option -cp/--custom-payloads requires a file path"
                exit 1
            fi
            custom_payload_path="$2"
            log_info "Using custom payload file: $custom_payload_path"
            shift 2
            ;;
        --encode)
            if [ -z "$2" ] || ! [[ "$2" =~ ^[1-3]$ ]]; then
                log_error "Option --encode requires a number between 1 and 3 (encoding level)"
                exit 1
            fi
            encoding_level="$2"
            log_info "URL encoding level set to: ${encoding_level}x"
            shift 2
            ;;
        -h|--help)
            echo "XSS Testing Script with Subdomain Enumeration"
            echo "Usage: $0 [OPTIONS] [domain]"
            echo "Options:"
            echo "  -f, --file <file>              Use a file containing URLs directly (skips crawling)"
            echo "  -cp, --custom-payloads <file>  Use custom payload file for dalfox"
            echo "  --callback-url <url>           Set callback URL for dalfox blind XSS detection"
            echo "  --encode <1-3>                 URL encode custom payloads (1=single, 2=double, 3=triple encoding)"
            echo "  --flush                        Enable automatic mode (skip interactive questions, enables gf filtering)"
            echo "  -h, --help                     Show this help message"
            echo ""
            echo "Features:"
            echo "  • Comprehensive subdomain enumeration with subfinder and chaos"
            echo "  • Optional gf xss filtering for focused testing (ask during execution)"
            echo "  • Parameter deduplication to avoid redundant scans"
            echo "  • Domain filtering to keep only target URLs"
            echo "  • Custom payload support with URL encoding (1x, 2x, 3x)"
            echo ""
            echo "Examples:"
            echo "  $0 example.com                                     # Standard XSS testing with subdomain enumeration"
            echo "  $0 -f urls.txt                                    # XSS testing on existing file (no crawling)"
            echo "  $0 -cp payloads.txt example.com                   # XSS testing with custom payloads"
            echo "  $0 -cp payloads.txt --encode 2 example.com        # XSS testing with double URL encoded payloads"
            echo "  $0 --callback-url https://burp.oastify.com example.com  # XSS testing with callback URL"
            echo "  $0 --flush example.com                             # Automatic mode with default values (no questions)"
            echo "  $0 -f urls.txt -cp payloads.txt --encode 3 --callback-url https://example.com --flush  # Full options"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use -h or --help for usage information"
            exit 1
            ;;
    esac
done

# Flag to indicate if any step needs to be rerun
rerun_steps=false

# Step 1: Handle domain input or file input
if [ "$skip_crawling" = true ]; then
    if [ ! -f "$url_file" ]; then
        log_error "File $url_file not found!"
        exit 1
    fi
    log_info "Using URL file: $url_file"
    # Extract domain from the first URL in the file for results directory
    first_url=$(head -n1 "$url_file")
    domain=$(echo "$first_url" | sed -E 's|https?://([^/]+).*|\1|')
    log_info "Extracted domain: $domain"
else
    echo -e "${CYAN}[?] Enter the target domain (e.g., example.com or https://example.com):${RESET}"
    read -p "Domain: " acceptdomain
    if [ -z "$acceptdomain" ]; then
        log_error "Domain cannot be empty."
        exit 1
    fi
    
    # Sanitize the input to extract the clean domain name
    original_domain=$(echo $acceptdomain | sed -E 's|https?://||' | sed 's|/.*||')
    log_info "Original domain: $original_domain"
    
    # Resolve canonical domain
    domain=$(resolve_canonical_domain "$original_domain")
    log_success "Using canonical domain: $domain"
fi

# Validate custom payload file if provided
if [ -n "$custom_payload_path" ]; then
    if [ ! -f "$custom_payload_path" ]; then
        log_error "Custom payload file $custom_payload_path not found!"
        exit 1
    fi
    if [ ! -r "$custom_payload_path" ]; then
        log_error "Custom payload file $custom_payload_path is not readable!"
        exit 1
    fi
    log_info "Custom payload file validated: $custom_payload_path"
    
    # Handle URL encoding if requested
    if [ "$encoding_level" -gt 0 ]; then
        if [ "$encoding_level" -gt 3 ]; then
            log_error "Encoding level must be between 1 and 3"
            exit 1
        fi
        
        # Create encoded payload file
        encoded_payload_path="results/encoded_payloads_${encoding_level}x.txt"
        mkdir -p results
        create_encoded_payloads "$custom_payload_path" "$encoding_level" "$encoded_payload_path"
        
        # Use encoded payload file instead of original
        custom_payload_path="$encoded_payload_path"
        log_success "Using ${encoding_level}x URL encoded payloads: $custom_payload_path"
    else
        log_info "Using original payloads without encoding"
    fi
else
    if [ "$encoding_level" -gt 0 ]; then
        log_warning "--encode option ignored because no custom payloads provided (-cp option missing)"
    fi
    log_info "Using default dalfox payloads"
fi

mkdir -p results/$domain

if [ "$skip_crawling" = false ]; then
    # Step 2: Run subfinder if file is missing
    if [ ! -f results/$domain/subdomains.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Generating subdomains with Subfinder..."
        subfinder -d $domain -o results/$domain/subdomains1.txt > /dev/null 2>&1
        rerun_steps=true
    fi

    # Step 3: Run Chaos if file is missing
    if [ ! -f results/$domain/subdomains.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Generating subdomains with Chaos..."
        export PDCP_API_KEY=a7d3238c-a31e-4a64-8f75-2d765dec5af2
        chaos-client -d $domain -silent -o results/$domain/subdomains2.txt > /dev/null 2>&1
        grep -v '^\*' results/$domain/subdomains2.txt > results/$domain/subdomains2_filtered.txt
        rerun_steps=true
    fi

    cat results/$domain/subdomains1.txt results/$domain/subdomains2_filtered.txt | sort -u | anew results/$domain/subdomains.txt > /dev/null 2>&1

    # Step 4: Run httpx if file is missing
    if [ ! -f results/$domain/activesubs.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Generating activesubs.txt..."
        httpx -l results/$domain/subdomains.txt -p 80,8080,443,8443 -o results/$domain/activesubs.txt -threads 200 -silent > /dev/null 2>&1
        rerun_steps=true
    fi


    # Step 5: Run waybackurls if file is missing
    if [ ! -f "results/$domain/wayback_results.txt" -a ! -f "wayback_results.txt" ]; then
        log_info "Generating wayback_results.txt..."
        cat "results/${domain}/activesubs.txt" | waybackurls | anew results/$domain/wayback_results.txt > /dev/null 2>&1
        rerun_steps=true
    else
        log_warning "Wayback_results already exists. Skipping..."
    fi

    # Step 6: Run gau if file is missing
    if [ ! -f "results/$domain/gau_results.txt" -a ! -f "gau_results.txt" ] || [ "$rerun_steps" = true ]; then
        log_info "Generating gau_results.txt..."
        cat "results/${domain}/activesubs.txt" | gau | anew results/$domain/gau_results.txt > /dev/null 2>&1
        rerun_steps=true
    else
        log_warning "GAU_results already exists. Skipping..."
    fi

    # Step 7: Run katana if file is missing
    if [ ! -f "results/$domain/katana_results.txt" -a ! -f "katana_results.txt" ] || [ "$rerun_steps" = true ]; then
        log_info "Generating katana.txt..."
        katana -silent -f "results/${domain}/activesubs.txt" -f url -d 10 -o results/$domain/katana_results.txt > /dev/null 2>&1
        rerun_steps=true
    else
        log_warning "Katana_results already exists. Skipping..."
    fi

    # Step 8: Filter out other subdomains  
    grep -E "https?://$domain(/|$)" results/$domain/katana_results.txt > results/$domain/filtered_katana_results.txt

    # Step 9: Merge results and remove duplicates if paths.txt is missing
    if [ ! -f results/$domain/paths.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Generating paths.txt..."
        cat results/$domain/wayback_results.txt results/$domain/gau_results.txt results/$domain/filtered_katana_results.txt | anew -q results/$domain/paths.txt > /dev/null 2>&1
        rerun_steps=true
    else
        log_warning "paths.txt already exists. Skipping..."
    fi

    # Step 10: Normalize and deduplicate URLs
    if [ ! -f results/$domain/uro1.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Normalize and deduplicate URLs..."
        grep -E '\?[^=]+=.+$' "results/${domain}/paths.txt" | uro | sort -u > "results/${domain}/urls1.txt"
        rerun_steps=true
    fi
    
    # Step 10.1: Filter URLs by domain(s) if requested
    if [ "$flush_mode" = true ]; then
        FILTER_INPUT=""
        log_info "Flush mode: Keeping all URLs including subdomains (default)"
    else
        printf "${CYAN}Enter domain(s) to filter URLs (comma-separated) or a file path (leave empty to keep all): ${RESET}"
        read -r FILTER_INPUT
    fi

    if [ -n "$FILTER_INPUT" ]; then
        if [ -f "$FILTER_INPUT" ]; then
            FILTER_DOMAINS=$(grep -v '^$' "$FILTER_INPUT" | sort -u | paste -sd',' -)
            log_info "Filtering URLs using domains from file: $FILTER_INPUT"
        else
            FILTER_DOMAINS="$FILTER_INPUT"
            log_info "Filtering URLs to keep only those from domain(s): $FILTER_DOMAINS"
        fi

        # Transform "a.com,b.com" in "a.com|b.com" for awk regex
        FILTER_REGEX=$(echo "$FILTER_DOMAINS" | sed 's/,/|/g')

        # URLs Filtering
        awk -v R="$FILTER_REGEX" 'BEGIN{IGNORECASE=1} 
            $0 ~ /^https?:\/\// {
                split($0,a,"/"); 
                host=a[3]; 
                sub(/:[0-9]+$/,"",host); 
                if(host ~ ("^(" R ")$")) print 
            }' "results/${domain}/urls1.txt" > "results/${domain}/urls1.tmp" \
            && mv "results/${domain}/urls1.tmp" "results/${domain}/urls1.txt"

        FILTERED_TARGET_COUNT=$(wc -l < "results/${domain}/urls1.txt")
        log_success "Filtered URLs belonging only to: $FILTER_DOMAINS -> $FILTERED_TARGET_COUNT URLs"

    else
        log_info "No filter applied. Keeping all URLs including subdomains."
    fi
    
    # Step 10.2: Parameter deduplication (optional)
    if [ "$flush_mode" = true ]; then
        DEDUPE_PARAMS="y"
        log_info "Flush mode: Enabling parameter deduplication automatically"
    else
        echo -e "${CYAN}[?] Do you want to deduplicate URLs based on parameters? (removes URLs with same parameters to avoid redundant scans)${RESET}"
        printf "Deduplicate parameters? [y/N]: "
        read -r DEDUPE_PARAMS
    fi
    
    if [[ "$DEDUPE_PARAMS" =~ ^[Yy]$ ]]; then
        log_info "Deduplicating URLs based on parameters..."
        DEDUPE_FILE="results/$domain/deduplicated_urls.txt"
        
        # Create a temporary file to store unique parameter patterns
        TEMP_PATTERNS=$(mktemp)
        
        # Process each URL to extract parameter pattern
        while IFS= read -r url; do
            # Extract the base URL (without parameters)
            base_url=$(echo "$url" | sed 's/\?.*$//')
            
            # Extract parameters and sort them to create a consistent pattern
            params=$(echo "$url" | grep -o '?.*' | sed 's/^?//' | tr '&' '\n' | sed 's/=.*$/=/' | sort | tr '\n' '&' | sed 's/&$//')
            
            # Create a pattern: base_url + sorted parameter names
            if [ -n "$params" ]; then
                pattern="${base_url}?${params}"
            else
                pattern="$base_url"
            fi
            
            # Check if this pattern already exists
            if ! grep -Fxq "$pattern" "$TEMP_PATTERNS"; then
                echo "$pattern" >> "$TEMP_PATTERNS"
                echo "$url" >> "$DEDUPE_FILE"
            fi
        done < "results/$domain/urls1.txt"
        
        # Clean up temporary file
        rm -f "$TEMP_PATTERNS"
        
        # Replace the urls1.txt file with deduplicated one
        mv "$DEDUPE_FILE" "results/$domain/urls1.txt"
        
        DEDUPE_COUNT=$(wc -l < "results/$domain/urls1.txt")
        log_success "Parameter deduplication completed: $DEDUPE_COUNT unique URLs"
    else
        log_info "Parameter deduplication skipped - keeping all URLs"
    fi

    # Step 11: Check live endpoints using httpx
    if [ ! -f results/$domain/live_uro1.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Check live endpoints using httpx..."
        httpx -l results/$domain/urls1.txt -o results/$domain/live_urls.txt -threads 200 -silent > /dev/null 2>&1
        rerun_steps=true
        sleep 2
        rm -rf results/$domain/urls1.txt
    fi
else
    # When using -f option, copy the provided file to live_urls.txt
    log_info "Using provided URL file, skipping crawling and subdomain enumeration steps..."
    cp "$url_file" "results/$domain/live_urls.txt"
    rerun_steps=true
fi

# Step 12: Optional gf xss filtering
if [ "$flush_mode" = true ]; then
    USE_GF_FILTER="y"
    log_info "Flush mode: Using gf xss filtering automatically"
else
    echo -e "${CYAN}[?] Do you want to filter URLs with gf xss patterns? (recommended for focused XSS testing)${RESET}"
    printf "Use gf xss filtering? [Y/n]: "
    read -r USE_GF_FILTER
fi

if [[ "$USE_GF_FILTER" =~ ^[Nn]$ ]]; then
    log_info "Skipping gf xss filtering - using all URLs for testing"
    cp "results/$domain/live_urls.txt" "results/$domain/xss_ready.txt"
    line_count=$(wc -l < results/$domain/xss_ready.txt)
    log_success "xss_ready.txt contains ${line_count} URLs ready for testing (no filtering applied)"
else
    if [ ! -f results/$domain/xss_ready.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Generating file with Potentially XSS URLs using gf xss patterns..."
        cat results/$domain/live_urls.txt | gf xss | tee results/$domain/xss_ready.txt > /dev/null 2>&1
        rerun_steps=true

        # Check if xss_ready.txt is empty and remove it if so
        if [ ! -s results/$domain/xss_ready.txt ]; then
            rm -f results/$domain/xss_ready.txt
        else
            # Display the number of lines in xss_ready.txt
            line_count=$(wc -l < results/$domain/xss_ready.txt)
            log_success "xss_ready.txt contains ${line_count} URLs ready for testing (filtered with gf xss)"
        fi
    fi
fi

# Check if we have XSS candidates
if [ ! -s "results/$domain/xss_ready.txt" ]; then
    log_error "No XSS candidates found. Skipping XSS testing..."
    exit 1
fi

log_success "Starting XSS testing phase with $(wc -l < results/$domain/xss_ready.txt) candidate URLs"

# Step 13: Run dalfox on xss_ready.txt
if [ -f results/$domain/xss_ready.txt ] && [ -s results/$domain/xss_ready.txt ]; then
    if [ ! -f results/$domain/Vulnerable_XSS.txt ] || [ "$rerun_steps" = true ]; then
        log_info "Running dalfox to generate Vulnerable_XSS.txt..."
        
        # Use callback URL if provided
        if [ -n "$callback_url" ]; then
            log_info "Using provided callback URL: $callback_url"
        else
            log_info "No callback URL provided - running without blind XSS detection"
        fi
        
        # Build dalfox command with options
        dalfox_cmd="dalfox file results/$domain/xss_ready.txt"
        
        # Add custom payload option if provided
        if [ -n "$custom_payload_path" ]; then
            dalfox_cmd="$dalfox_cmd --custom-payload $custom_payload_path --only-custom-payload"
        fi
        
        # Add callback URL if provided
        if [ -n "$callback_url" ]; then
            dalfox_cmd="$dalfox_cmd -b $callback_url"
        fi
        
        # Add common options
        dalfox_cmd="$dalfox_cmd -o results/$domain/Vulnerable_XSS.txt --waf-evasion --user-agent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/58.0.3029.110 Safari/537.3'"
        
        # Execute dalfox command
        eval $dalfox_cmd
        log_success "Dalfox XSS testing completed"
    fi
else
    log_error "No XSS candidate URLs found."
fi

# Summary
echo
echo -e "${CYAN}========== XSS TESTING SUMMARY ==========${RESET}"
echo -e "${GREEN}[✓] XSS candidates: ${YELLOW}results/$domain/xss_ready.txt${RESET}"
if [ -f "results/$domain/Vulnerable_XSS.txt" ]; then
    echo -e "${GREEN}[✓] XSS vulnerabilities: ${YELLOW}results/$domain/Vulnerable_XSS.txt${RESET}"
    
    # Check if vulnerabilities were found
    if [ -s "results/$domain/Vulnerable_XSS.txt" ]; then
        VULN_COUNT=$(grep -c "POC\|VULNERABLE" "results/$domain/Vulnerable_XSS.txt" 2>/dev/null || echo "0")
        if [ "$VULN_COUNT" -gt 0 ]; then
            echo -e "${RED}[!] ${VULN_COUNT} potential XSS vulnerabilities detected!${RESET}"
        else
            echo -e "${GREEN}[✓] No XSS vulnerabilities found. Keep testing!${RESET}"
        fi
    fi
fi

echo -e "${CYAN}========== STATISTICS ============${RESET}"
if [ "$skip_crawling" = true ]; then
    echo -e "${GREEN}Mode: ${YELLOW}Existing file analysis${RESET}"
    echo -e "${GREEN}Source file: ${YELLOW}$url_file${RESET}"
else
    echo -e "${GREEN}Mode: ${YELLOW}Full crawling with subdomain enumeration${RESET}"
    echo -e "${GREEN}Target domain: ${YELLOW}$domain${RESET}"
    if [ -f "results/$domain/subdomains.txt" ]; then
        SUBDOMAIN_COUNT=$(wc -l < "results/$domain/subdomains.txt" 2>/dev/null || echo "0")
        echo -e "${GREEN}Subdomains found: ${YELLOW}$SUBDOMAIN_COUNT${RESET}"
    fi
    if [ -f "results/$domain/activesubs.txt" ]; then
        ACTIVE_SUB_COUNT=$(wc -l < "results/$domain/activesubs.txt" 2>/dev/null || echo "0")
        echo -e "${GREEN}Active subdomains: ${YELLOW}$ACTIVE_SUB_COUNT${RESET}"
    fi
fi
echo -e "${GREEN}XSS candidate URLs: ${YELLOW}$(wc -l < results/$domain/xss_ready.txt 2>/dev/null || echo "0")${RESET}"
echo -e "${GREEN}Results directory: ${YELLOW}results/$domain/${RESET}"
echo -e "${CYAN}===================================${RESET}"

log_success "XSS automation completed successfully!"


