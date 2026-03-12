#!/usr/bin/env bash
# =============================================================================
#  web_enum.sh — Web Enumeration Script for Penetration Testing Reconnaissance
#  Author  : Security Assessment Toolkit
#  Version : 2.0.0
#  Usage   : ./web_enum.sh -t <target> [OPTIONS]
#  Note    : Run only against targets you have explicit written permission to test
# =============================================================================

set -uo pipefail
IFS=$'\n\t'

# ─── COLORS ──────────────────────────────────────────────────────────────────
RED='\033[0;31m';    GREEN='\033[0;32m';  YELLOW='\033[1;33m'
BLUE='\033[0;34m';   CYAN='\033[0;36m';  BOLD='\033[1m';  NC='\033[0m'

# ─── DEFAULTS ────────────────────────────────────────────────────────────────
TARGET=""
OUTPUT_DIR=""
THREADS=10
TIMEOUT=10
WORDLIST="/usr/share/wordlists/dirb/common.txt"
USER_AGENT="Mozilla/5.0 (X11; Linux x86_64; rv:102.0) Gecko/20100101 Firefox/102.0"
MODULES="all"         # comma-separated: dns,http,ports,dirs,tech,ssl,emails,waf
VERBOSE=false
SKIP_CONFIRM=false

# ─── HELPERS ─────────────────────────────────────────────────────────────────
BG_RED=$'\e[41m'
NC=$'\e[0m' # No Color (Reset)
banner() {
cat <<EOF
 ██╗    ██╗███████╗██████╗      ███████╗███╗   ██╗██╗   ██╗███╗   ███╗
 ██║    ██║██╔════╝██╔══██╗     ██╔════╝████╗  ██║██║   ██║████╗ ████║
 ██║ █╗ ██║█████╗  ██████╔╝     █████╗  ██╔██╗ ██║██║   ██║██╔████╔██║
 ██║███╗██║██╔══╝  ██╔══██╗     ██╔══╝  ██║╚██╗██║██║   ██║██║╚██╔╝██║
 ╚███╔███╔╝███████╗██████╔╝     ███████╗██║ ╚████║╚██████╔╝██║ ╚═╝ ██║
  ╚══╝╚══╝ ╚══════╝╚═════╝      ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝     ╚═╝
                     Web Enumeration Script v2.0(by ${BG_RED}Moamen Elmaghrabi${NC})
EOF
}

log()     { echo -e "${BOLD}[*]${NC} $*"; }
success() { echo -e "${GREEN}[+]${NC} $*"; }
warn()    { echo -e "${YELLOW}[!]${NC} $*"; }
error()   { echo -e "${RED}[-]${NC} $*" >&2; }
section() { echo -e "\n${CYAN}${BOLD}╔══[ $* ]${NC}"; }
verbose() { $VERBOSE && echo -e "${BLUE}[v]${NC} $*" || true; }

usage() {
cat <<EOF
${BOLD}USAGE:${NC}
  $0 -t <target> [OPTIONS]

${BOLD}OPTIONS:${NC}
  -t  <target>    Target domain or IP (required)
  -o  <dir>       Output directory  (default: ./enum_<target>_<date>)
  -m  <modules>   Comma-separated modules to run (default: all)
                  Choices: dns, http, ports, dirs, tech, ssl, emails, waf
  -w  <wordlist>  Wordlist for directory brute-force
  -T  <threads>   Number of threads (default: 10)
  -x  <timeout>   Request timeout in seconds (default: 10)
  -u  <agent>     Custom User-Agent string
  -v              Verbose output
  -y              Skip confirmation prompt
  -h              Show this help

${BOLD}EXAMPLES:${NC}
  $0 -t example.com
  $0 -t 192.168.1.10 -m dns,ports,http -o /tmp/results
  $0 -t example.com -w /usr/share/wordlists/dirbuster/medium.txt -T 20

${BOLD}⚠  LEGAL:${NC} Only test systems you have explicit written authorization to assess.
EOF
exit 0
}

# ─── ARGUMENT PARSING ────────────────────────────────────────────────────────
[[ $# -eq 0 ]] && usage
while getopts ":t:o:m:w:T:x:u:vyh" opt; do
  case $opt in
    t) TARGET="$OPTARG"    ;;
    o) OUTPUT_DIR="$OPTARG" ;;
    m) MODULES="$OPTARG"   ;;
    w) WORDLIST="$OPTARG"  ;;
    T) THREADS="$OPTARG"   ;;
    x) TIMEOUT="$OPTARG"   ;;
    u) USER_AGENT="$OPTARG" ;;
    v) VERBOSE=true         ;;
    y) SKIP_CONFIRM=true    ;;
    h) usage                ;;
    :) error "Option -$OPTARG requires an argument."; exit 1 ;;
    \?) error "Unknown option: -$OPTARG"; exit 1 ;;
  esac
done

[[ -z "$TARGET" ]] && { error "Target (-t) is required."; usage; }

# Strip protocol if provided
TARGET="${TARGET#http://}"; TARGET="${TARGET#https://}"; TARGET="${TARGET%%/*}"

# ─── SETUP OUTPUT DIR ────────────────────────────────────────────────────────
[[ -z "$OUTPUT_DIR" ]] && OUTPUT_DIR="./enum_${TARGET//./_}_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"/{dns,http,ports,dirs,tech,ssl,emails,waf,raw}
REPORT="$OUTPUT_DIR/REPORT.md"
LOG="$OUTPUT_DIR/enum.log"

exec > >(tee -a "$LOG") 2>&1

# ─── TOOL CHECK ──────────────────────────────────────────────────────────────
MISSING_TOOLS=()
check_tool() { command -v "$1" &>/dev/null || MISSING_TOOLS+=("$1"); }

check_tool curl; check_tool dig; check_tool nmap; check_tool whois
check_tool nslookup; check_tool host; check_tool openssl
command -v gobuster &>/dev/null || command -v ffuf &>/dev/null || MISSING_TOOLS+=("gobuster/ffuf")
command -v whatweb &>/dev/null || command -v curl &>/dev/null   # curl fallback for tech

# ─── CONFIRMATION ────────────────────────────────────────────────────────────
banner
echo ""
warn "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
warn "  LEGAL NOTICE: Run ONLY on systems you are"
warn "  explicitly authorized to test in writing."
warn "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
log "Target   : ${BOLD}$TARGET${NC}"
log "Output   : $OUTPUT_DIR"
log "Modules  : $MODULES"
log "Threads  : $THREADS"
log "Started  : $(date)"

if [[ ${#MISSING_TOOLS[@]} -gt 0 ]]; then
  warn "Missing optional tools (some checks may be skipped): ${MISSING_TOOLS[*]}"
fi

if ! $SKIP_CONFIRM; then
  echo ""
  read -rp "$(echo -e "${YELLOW}Proceed? [y/N]:${NC} ")" confirm
  [[ "${confirm,,}" != "y" ]] && { log "Aborted."; exit 0; }
fi

# ─── REPORT INIT ─────────────────────────────────────────────────────────────
cat > "$REPORT" <<EOF
# Web Enumeration Report
- **Target:** \`$TARGET\`
- **Date:** $(date)
- **Output:** \`$OUTPUT_DIR\`

---
EOF

append_report() { echo -e "$*" >> "$REPORT"; }

# ─── MODULE: DNS ─────────────────────────────────────────────────────────────
run_dns() {
  section "DNS ENUMERATION"
  local out="$OUTPUT_DIR/dns"
  append_report "## DNS Enumeration"

  log "Whois lookup..."
  whois "$TARGET" > "$out/whois.txt" 2>/dev/null && success "Whois saved" || warn "whois failed"

  log "A / AAAA / MX / NS / TXT / SOA records..."
  for type in A AAAA MX NS TXT SOA CNAME; do
    verbose "Querying $type..."
    dig +noall +answer "$TARGET" "$type" 2>/dev/null >> "$out/dns_records.txt"
  done
  cat "$out/dns_records.txt"
  append_report "\`\`\`\n$(cat "$out/dns_records.txt")\n\`\`\`"

  log "Reverse DNS..."
  local ip
  ip=$(dig +short "$TARGET" A | head -1)
  if [[ -n "$ip" ]]; then
    host "$ip" > "$out/reverse_dns.txt" 2>/dev/null
    success "IP: $ip | $(cat "$out/reverse_dns.txt")"
    append_report "**Resolved IP:** \`$ip\`"
  fi

  if $IS_IP; then
    warn "Skipping zone transfer and subdomain brute-force — target is an IP"
  else
    log "Zone transfer attempt (AXFR)..."
    local ns_servers
    ns_servers=$(dig +short "$TARGET" NS 2>/dev/null || true)
    for ns in $ns_servers; do
      verbose "Trying zone transfer on $ns..."
      dig axfr "$TARGET" "@$ns" > "$out/zone_transfer_${ns//[^a-zA-Z0-9]/_}.txt" 2>/dev/null || true
      if grep -q "Transfer failed\|connection refused\|no servers" "$out/zone_transfer_${ns//[^a-zA-Z0-9]/_}.txt" 2>/dev/null; then
        verbose "Zone transfer refused by $ns"
      else
        success "Possible zone transfer data from $ns!"
      fi
    done

    log "Subdomain brute-force (basic)..."
    local subs=("www" "mail" "ftp" "admin" "api" "dev" "staging" "test" "vpn"
                 "remote" "blog" "shop" "portal" "cdn" "static" "assets" "app"
                 "mobile" "beta" "old" "backup" "mx" "smtp" "pop" "imap" "ns1" "ns2"
                 "db" "database" "git" "svn" "jenkins" "jira" "confluence" "support")
    > "$out/subdomains.txt"
    for sub in "${subs[@]}"; do
      local result
      result=$(dig +short "${sub}.${TARGET}" A 2>/dev/null | head -1 || true)
      if [[ -n "$result" ]]; then
        echo "${sub}.${TARGET} -> $result" | tee -a "$out/subdomains.txt"
      fi
    done
    if [[ -s "$out/subdomains.txt" ]]; then
      success "Subdomains found:"
      cat "$out/subdomains.txt"
    else
      warn "No common subdomains resolved"
    fi
    append_report "\n**Subdomains:**\n\`\`\`\n$(cat "$out/subdomains.txt" 2>/dev/null || echo "None")\n\`\`\`"
  fi
}

# ─── MODULE: HTTP ─────────────────────────────────────────────────────────────
run_http() {
  section "HTTP ENUMERATION"
  local out="$OUTPUT_DIR/http"
  append_report "## HTTP Enumeration"

  for proto in http https; do
    local url="${proto}://${TARGET}"
    log "Probing $url ..."

    local headers
    headers=$(curl -sk -m "$TIMEOUT" -A "$USER_AGENT" -I "$url" 2>/dev/null)
    if [[ -n "$headers" ]]; then
      echo "$headers" > "$out/headers_${proto}.txt"
      success "$proto is OPEN"
      echo "$headers"
      append_report "\n### $proto Headers\n\`\`\`\n$headers\n\`\`\`"

      # Interesting headers
      for hdr in Server X-Powered-By X-Frame-Options Content-Security-Policy \
                 Strict-Transport-Security X-Content-Type-Options Set-Cookie \
                 Access-Control-Allow-Origin X-Generator; do
        local val
        val=$(echo "$headers" | grep -i "^${hdr}:" | head -1)
        [[ -n "$val" ]] && success "  $val"
      done

      # HTTP Methods
      log "Testing allowed HTTP methods..."
      curl -sk -m "$TIMEOUT" -A "$USER_AGENT" -X OPTIONS "$url" -I 2>/dev/null \
        | grep -i "Allow:" | tee "$out/allowed_methods_${proto}.txt"

      # Robots & Sitemap
      for path in /robots.txt /sitemap.xml /.well-known/security.txt /crossdomain.xml \
                  /clientaccesspolicy.xml /.htaccess /.env /web.config /phpinfo.php \
                  /server-status /server-info /elmah.axd /_profiler; do
        local code
        code=$(curl -sk -m "$TIMEOUT" -A "$USER_AGENT" -o /dev/null -w "%{http_code}" "${url}${path}")
        if [[ "$code" =~ ^(200|301|302|403)$ ]]; then
          echo "[$code] ${url}${path}" | tee -a "$out/interesting_paths_${proto}.txt"
        fi
      done

    else
      warn "$proto not responding"
    fi
  done
}

# ─── MODULE: PORTS ───────────────────────────────────────────────────────────
run_ports() {
  section "PORT SCANNING"
  local out="$OUTPUT_DIR/ports"
  append_report "## Port Scan"

  if command -v nmap &>/dev/null; then
    log "Running nmap top-1000 TCP scan..."
    nmap -sV -sC --open -T4 -oN "$out/nmap_top1000.txt" \
         -oX "$out/nmap_top1000.xml" "$TARGET" 2>/dev/null
    grep -E "^[0-9]|open|OS|Service" "$out/nmap_top1000.txt" | tee "$out/nmap_summary.txt"
    append_report "\`\`\`\n$(cat "$out/nmap_summary.txt")\n\`\`\`"

    log "Running nmap UDP top-20 scan (requires root)..."
    if [[ $EUID -eq 0 ]]; then
      nmap -sU --top-ports 20 -T4 -oN "$out/nmap_udp.txt" "$TARGET" 2>/dev/null
    else
      warn "UDP scan skipped — requires root privileges"
    fi
  else
    warn "nmap not found — using basic port check with /dev/tcp..."
    local common_ports=(21 22 23 25 53 80 110 111 135 139 143 443 445 993 995 1723
                        3306 3389 5900 6379 8080 8443 8888 9200 27017)
    for port in "${common_ports[@]}"; do
      (echo >/dev/tcp/"$TARGET"/"$port") 2>/dev/null \
        && echo "OPEN: $TARGET:$port" | tee -a "$out/open_ports.txt"
    done
  fi
}

# ─── MODULE: DIRS ────────────────────────────────────────────────────────────
run_dirs() {
  section "DIRECTORY & FILE BRUTEFORCE"
  local out="$OUTPUT_DIR/dirs"
  append_report "## Directory Enumeration"

  [[ ! -f "$WORDLIST" ]] && { warn "Wordlist not found: $WORDLIST — skipping"; return; }

  local url="http://${TARGET}"
  # Prefer https if available
  curl -sk -m "$TIMEOUT" "https://${TARGET}" &>/dev/null && url="https://${TARGET}"

  if command -v gobuster &>/dev/null; then
    log "Running gobuster against $url ..."
    gobuster dir -u "$url" -w "$WORDLIST" -t "$THREADS" \
      -o "$out/gobuster.txt" -q --timeout "${TIMEOUT}s" \
      -a "$USER_AGENT" -b "404,400" 2>/dev/null \
      | tee "$out/gobuster_live.txt"
    append_report "\`\`\`\n$(head -50 "$out/gobuster.txt" 2>/dev/null)\n\`\`\`"

  elif command -v ffuf &>/dev/null; then
    log "Running ffuf against $url ..."
    ffuf -u "${url}/FUZZ" -w "$WORDLIST" -t "$THREADS" \
      -timeout "$TIMEOUT" -mc 200,201,204,301,302,307,401,403 \
      -o "$out/ffuf.json" -of json -s 2>/dev/null \
      | tee "$out/ffuf_live.txt"
    append_report "\`\`\`\n$(head -50 "$out/ffuf_live.txt" 2>/dev/null)\n\`\`\`"
  else
    warn "Neither gobuster nor ffuf found — skipping directory brute-force"
  fi
}

# ─── MODULE: TECH ────────────────────────────────────────────────────────────
run_tech() {
  section "TECHNOLOGY FINGERPRINTING"
  local out="$OUTPUT_DIR/tech"
  append_report "## Technology Fingerprinting"

  if command -v whatweb &>/dev/null; then
    log "Running WhatWeb..."
    whatweb --color=never -a 3 "http://${TARGET}" 2>/dev/null | tee "$out/whatweb.txt"
    whatweb --color=never -a 3 "https://${TARGET}" 2>/dev/null >> "$out/whatweb.txt" 2>&1
    append_report "\`\`\`\n$(cat "$out/whatweb.txt")\n\`\`\`"
  else
    log "Fingerprinting via headers (whatweb not installed)..."
    local url="http://${TARGET}"
    curl -sk -m "$TIMEOUT" -A "$USER_AGENT" -I "$url" 2>/dev/null > "$out/tech_headers.txt"

    # Detect CMS / frameworks
    local body
    body=$(curl -sk -m "$TIMEOUT" -A "$USER_AGENT" "$url" 2>/dev/null)
    for sig in "WordPress" "Joomla" "Drupal" "Magento" "Laravel" "Django" "Flask" \
               "Ruby on Rails" "ASP.NET" "Nginx" "Apache" "Tomcat" "IIS" "Cloudflare" \
               "jQuery" "React" "Angular" "Vue.js" "Bootstrap" "wp-content" "wp-json"; do
      echo "$body" | grep -qi "$sig" && echo "DETECTED: $sig" | tee -a "$out/cms_detect.txt" || true
    done
    [[ -s "$out/cms_detect.txt" ]] && append_report "\`\`\`\n$(cat "$out/cms_detect.txt")\n\`\`\`"
  fi

  # Meta generator tag
  log "Checking meta generator..."
  curl -sk -m "$TIMEOUT" -A "$USER_AGENT" "http://${TARGET}" 2>/dev/null \
    | grep -i 'meta.*generator' | tee "$out/meta_generator.txt"
}

# ─── MODULE: SSL ─────────────────────────────────────────────────────────────
run_ssl() {
  section "SSL/TLS INSPECTION"
  local out="$OUTPUT_DIR/ssl"
  append_report "## SSL/TLS"

  log "Retrieving certificate info..."
  echo | openssl s_client -connect "${TARGET}:443" -servername "$TARGET" \
    2>/dev/null > "$out/ssl_raw.txt"

  openssl s_client -connect "${TARGET}:443" -servername "$TARGET" 2>/dev/null \
    | openssl x509 -noout -text 2>/dev/null > "$out/ssl_cert.txt"

  local subject issuer dates
  subject=$(grep "Subject:" "$out/ssl_cert.txt" 2>/dev/null | head -1)
  issuer=$(grep "Issuer:" "$out/ssl_cert.txt" 2>/dev/null | head -1)
  dates=$(grep -A2 "Validity" "$out/ssl_cert.txt" 2>/dev/null)
  local sans
  sans=$(grep -A1 "Subject Alternative Name" "$out/ssl_cert.txt" 2>/dev/null | tail -1)

  echo "$subject"; echo "$issuer"; echo "$dates"; echo "SANs: $sans"
  append_report "- **Subject:** $subject\n- **Issuer:** $issuer\n- **SANs:** $sans"

  log "Testing SSL protocols & ciphers..."
  local result=""
  for proto in ssl2 ssl3 tls1 tls1_1 tls1_2 tls1_3; do
    result=$(echo | openssl s_client -connect "${TARGET}:443" -"$proto" 2>&1 | head -1 || true)
    echo "[$proto] $result" | tee -a "$out/ssl_protos.txt"
  done
  append_report "\n\`\`\`\n$(cat "$out/ssl_protos.txt")\n\`\`\`"
}

# ─── MODULE: EMAILS ──────────────────────────────────────────────────────────
run_emails() {
  section "EMAIL & CONTACT HARVESTING"
  local out="$OUTPUT_DIR/emails"
  append_report "## Email Harvesting"

  log "Extracting emails from homepage..."
  curl -sk -m "$TIMEOUT" -A "$USER_AGENT" "https://${TARGET}" 2>/dev/null \
    | grep -oE '[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}' \
    | sort -u | tee "$out/emails_homepage.txt"

  log "Checking SPF/DMARC records..."
  dig +short TXT "$TARGET" | grep -i "spf\|v=spf" | tee "$out/spf.txt"
  dig +short TXT "_dmarc.${TARGET}" | tee "$out/dmarc.txt"
  dig +short TXT "_domainkey.${TARGET}" | tee "$out/dkim.txt"

  append_report "\`\`\`\n$(cat "$out/emails_homepage.txt" 2>/dev/null || echo "None found")\n\`\`\`"
}

# ─── MODULE: WAF ─────────────────────────────────────────────────────────────
run_waf() {
  section "WAF / CDN DETECTION"
  local out="$OUTPUT_DIR/waf"
  append_report "## WAF / CDN Detection"

  log "Sending probe requests..."
  local url="https://${TARGET}"
  # Send a payload that most WAFs react to
  local waf_resp
  waf_resp=$(curl -sk -m "$TIMEOUT" -A "$USER_AGENT" \
    -o /dev/null -D - \
    "${url}/?id=1'%20OR%20'1'='1&cmd=<script>alert(1)</script>" 2>/dev/null)

  echo "$waf_resp" > "$out/waf_probe.txt"

  # Fingerprint WAF via headers
  for sig in "cloudflare" "sucuri" "incapsula" "akamai" "aws-waf" "barracuda" \
             "f5-bigip" "fortiweb" "reblaze" "wallarm" "modsecurity" "imperva" \
             "__cfduid" "x-sucuri" "x-check-cacheable"; do
    grep -qi "$sig" "$out/waf_probe.txt" 2>/dev/null \
      && success "WAF/CDN Detected: $sig" | tee -a "$out/waf_detected.txt" || true
  done

  local code
  code=$(curl -sk -m "$TIMEOUT" -o /dev/null -w "%{http_code}" \
    "${url}/?id=1'%20OR%20'1'='1")
  echo "Response code to SQLi probe: $code" | tee -a "$out/waf_detected.txt"
  [[ "$code" == "403" || "$code" == "406" || "$code" == "429" ]] \
    && success "WAF likely present (blocked with $code)" \
    || warn "No WAF block detected (code: $code)"

  append_report "\`\`\`\n$(cat "$out/waf_detected.txt" 2>/dev/null || echo "No WAF detected")\n\`\`\`"
}

# ─── IP vs DOMAIN DETECTION ──────────────────────────────────────────────────
IS_IP=false
if [[ "$TARGET" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
  IS_IP=true
  log "Target detected as IP address — DNS subdomain/zone checks will be skipped"
fi

# ─── MAIN ORCHESTRATOR ───────────────────────────────────────────────────────
# Fix: use comma-wrapped grep so "waf" doesn't match "waf" inside "dwaf" etc.
should_run() {
  local mod="$1"
  if [[ "$MODULES" == "all" ]]; then
    return 0
  fi
  echo ",$MODULES," | grep -qi ",${mod},"
}

# Wrapper: run a module but never let it kill the whole script
run_module() {
  local name="$1"
  local func="$2"
  if should_run "$name"; then
    ( $func ) || warn "Module '$name' encountered an error but continuing..."
  fi
}

START_TIME=$SECONDS

run_module dns    run_dns
run_module http   run_http
run_module ports  run_ports
run_module dirs   run_dirs
run_module tech   run_tech
run_module ssl    run_ssl
run_module emails run_emails
run_module waf    run_waf

# ─── SUMMARY ─────────────────────────────────────────────────────────────────
ELAPSED=$(( SECONDS - START_TIME ))
section "ENUMERATION COMPLETE"
success "Duration : ${ELAPSED}s"
success "Results  : $OUTPUT_DIR"
success "Report   : $REPORT"
success "Log      : $LOG"

append_report "\n---\n> Completed in ${ELAPSED}s — $(date)"

echo ""
echo -e "${BOLD}${GREEN}Output structure:${NC}"
find "$OUTPUT_DIR" -type f | sort | sed "s|$OUTPUT_DIR/||" | column
