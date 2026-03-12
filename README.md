<div align="center">

```
 ██╗    ██╗███████╗██████╗      ███████╗███╗   ██╗██╗   ██╗███╗   ███╗
 ██║    ██║██╔════╝██╔══██╗     ██╔════╝████╗  ██║██║   ██║████╗ ████║
 ██║ █╗ ██║█████╗  ██████╔╝     █████╗  ██╔██╗ ██║██║   ██║██╔████╔██║
 ██║███╗██║██╔══╝  ██╔══██╗     ██╔══╝  ██║╚██╗██║██║   ██║██║╚██╔╝██║
 ╚███╔███╔╝███████╗██████╔╝     ███████╗██║ ╚████║╚██████╔╝██║ ╚═╝ ██║
  ╚══╝╚══╝ ╚══════╝╚═════╝      ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝     ╚═╝
```

# 🔍 Web Enumeration Script

**A professional Bash-based web reconnaissance tool for penetration testers**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Platform: Linux](https://img.shields.io/badge/Platform-Linux-orange.svg)]()
[![Version: 2.0.0](https://img.shields.io/badge/Version-2.0.0-red.svg)]()
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

</div>

---

## ⚠️ Legal Disclaimer

> **This tool is intended for authorized security assessments only.**
> Running this script against systems without **explicit written permission** is illegal and unethical.
> The author assumes no liability for any misuse or damage caused by this tool.
> Always obtain proper authorization before conducting any penetration test.

---

## 📖 Table of Contents

- [About](#-about)
- [Features](#-features)
- [Modules](#-modules)
- [Requirements](#-requirements)
- [Installation](#-installation)
- [Usage](#-usage)
- [Output Structure](#-output-structure)
- [Examples](#-examples)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🧠 About

`web_enum.sh` is a modular, professional-grade web reconnaissance script designed to help penetration testers and security researchers perform comprehensive enumeration of web targets before an engagement. It automates the most common recon tasks into a single, well-organized run with clean output and a generated Markdown report.

It is built to work with standard Linux tools and gracefully degrades if optional tools are not installed.

---

## ✨ Features

- 🔎 **8 independent enumeration modules** — run all or pick specific ones
- 📁 **Organized output** — each module saves results in its own directory
- 📝 **Auto-generated Markdown report** — ready to paste into your pentest notes
- 🛡️ **WAF / CDN fingerprinting** via probe requests and header analysis
- 🌐 **SSL/TLS inspection** — certificate details, SANs, and protocol support
- 🤖 **Tool auto-detection** — uses gobuster or ffuf (whichever is installed)
- ⚙️ **Fully configurable** — threads, timeout, wordlist, user-agent, and more
- 🎨 **Color-coded terminal output** for quick visual scanning
- 📜 **Full session log** saved alongside results

---

## 📦 Modules

| Module    | Description |
|-----------|-------------|
| `dns`     | Whois, A/MX/NS/TXT/SOA records, zone transfer attempt (AXFR), subdomain brute-force |
| `http`    | Response headers, server fingerprinting, HTTP methods, robots.txt, and interesting paths |
| `ports`   | nmap top-1000 TCP scan + UDP top-20 scan (with raw `/dev/tcp` fallback) |
| `dirs`    | Directory and file brute-force via `gobuster` or `ffuf` |
| `tech`    | CMS and framework detection (WordPress, Drupal, Laravel, Django, etc.) |
| `ssl`     | Certificate info, Subject Alternative Names, protocol support (SSLv2 → TLS 1.3) |
| `emails`  | Email harvesting from homepage, SPF / DMARC / DKIM record extraction |
| `waf`     | WAF/CDN detection via crafted payloads and header fingerprinting |

---

## 🔧 Requirements

### Required (core functionality)
| Tool | Purpose |
|------|---------|
| `bash` ≥ 4.0 | Script runtime |
| `curl` | HTTP probing and header extraction |
| `dig` | DNS queries |
| `nslookup` | DNS resolution |
| `host` | Reverse DNS |
| `whois` | Domain registration lookup |
| `openssl` | SSL/TLS inspection |
| `nmap` | Port scanning |

### Optional (enhance functionality)
| Tool | Purpose | Install |
|------|---------|---------|
| `gobuster` | Directory brute-force | `apt install gobuster` |
| `ffuf` | Directory brute-force (fallback) | `apt install ffuf` |
| `whatweb` | Technology fingerprinting | `apt install whatweb` |

### Wordlists
The script defaults to `/usr/share/wordlists/dirb/common.txt`. Install with:
```bash
apt install wordlists
# or
apt install dirb
```

---

## 🚀 Installation

```bash
# Clone the repository
git clone https://github.com/moamenx8/web_enum-tool.git
cd web_enum-tool

# Make the script executable
chmod +x web_enum.sh

# (Optional) Install dependencies on Debian/Ubuntu
sudo apt update && sudo apt install -y nmap curl whois dnsutils openssl gobuster whatweb wordlists
```

---

## 💻 Usage

```
USAGE:
  ./web_enum.sh -t <target> [OPTIONS]

OPTIONS:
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
  -h              Show help
```

---

## 📂 Output Structure

After running the script, results are organized as follows:

```
enum_example_com_20240101_120000/
├── REPORT.md               ← Auto-generated summary report
├── enum.log                ← Full session log
├── dns/
│   ├── whois.txt
│   ├── dns_records.txt
│   ├── subdomains.txt
│   └── zone_transfer_*.txt
├── http/
│   ├── headers_http.txt
│   ├── headers_https.txt
│   ├── interesting_paths_http.txt
│   └── allowed_methods_http.txt
├── ports/
│   ├── nmap_top1000.txt
│   ├── nmap_top1000.xml
│   └── nmap_udp.txt
├── dirs/
│   └── gobuster.txt / ffuf.json
├── tech/
│   ├── whatweb.txt
│   └── cms_detect.txt
├── ssl/
│   ├── ssl_cert.txt
│   └── ssl_protos.txt
├── emails/
│   ├── emails_homepage.txt
│   ├── spf.txt
│   └── dmarc.txt
└── waf/
    ├── waf_probe.txt
    └── waf_detected.txt
```

---

## 📋 Examples

**Full enumeration against a domain:**
```bash
./web_enum.sh -t example.com
```

**Run specific modules only:**
```bash
./web_enum.sh -t example.com -m dns,ports,http
```

**Custom wordlist with more threads:**
```bash
./web_enum.sh -t example.com -w /usr/share/wordlists/dirbuster/directory-list-2.3-medium.txt -T 25
```

**Save results to a specific directory:**
```bash
./web_enum.sh -t 192.168.1.10 -o /tmp/client_recon
```

**Skip confirmation (for automation/pipelines):**
```bash
./web_enum.sh -t example.com -y
```

**Verbose mode with custom user-agent:**
```bash
./web_enum.sh -t example.com -v -u "CustomBot/1.0"
```

---

## 🤝 Contributing

Contributions are welcome! Here's how to get involved:

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/add-new-module`)
3. **Commit** your changes (`git commit -m 'Add: new OSINT module'`)
4. **Push** to the branch (`git push origin feature/add-new-module`)
5. **Open** a Pull Request

### Ideas for contributions
- [ ] OSINT module (Shodan, crt.sh, VirusTotal lookups)
- [ ] CMS-specific scanners (wpscan, droopescan integration)
- [ ] HTML report output
- [ ] Slack/Discord webhook notifications
- [ ] Docker container support

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

<div align="center">

Made with ❤️ for the security community

**⭐ Star this repo if you find it useful!**

</div>
