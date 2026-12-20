# ZeroScanner

**ZeroScanner** is a lightweight Bash-based TCP connectivity checker. It checks a short list of common TCP ports on **one private IPv4 host**, displays the results in the terminal, and saves TXT and CSV reports.

> Use ZeroScanner only on systems and networks you own or have explicit permission to assess.

## Features

- Checks 17 commonly used TCP ports on one target host.
- Identifies common service names associated with those ports.
- Displays a colored terminal interface and scan progress.
- Saves a readable TXT report and a CSV report.
- Allows an output directory and connection timeout to be selected.
- Restricts targets to RFC1918 private IPv4 address ranges.

## Requirements

- Bash 4 or later.
- `timeout` from GNU coreutils (normally present on Kali Linux).
- A Linux environment with Bash TCP `/dev/tcp` support.

No Python packages or third-party scanning tools are required.

## Installation

Clone the repository:

```bash
git clone https://github.com/YOUR-USERNAME/ZeroScanner.git
cd ZeroScanner
chmod +x ZeroScanner.sh
```

Replace `YOUR-USERNAME` with your GitHub username.
## Screenshots

### Startup Interface
![Startup](https://github.com/Subzero-o/ZeroScanner/blob/main/screenshots/Screenshot_20261220_182039_Termux.jpg)

### Live Scan
![Scanning](https://github.com/Subzero-o/ZeroScanner/blob/main/screenshots/Screenshot_20261220_182055_Termux.jpg)

### Scan Results
![Results](https://github.com/Subzero-o/ZeroScanner/blob/main/screenshots/Screenshot_20261220_182103_Termux.jpg)

## Usage

Show help:

```bash
./ZeroScanner.sh --help
```

Scan one private lab host:

```bash
./ZeroScanner.sh 192.168.1.10
```

Choose a report directory:

```bash
./ZeroScanner.sh --output ./reports 192.168.1.10
```

Set the per-port connection timeout (1–5 seconds):

```bash
./ZeroScanner.sh --timeout 2 192.168.1.10
```

The tool writes timestamped `.txt` and `.csv` reports into `./ZeroScanner-reports` by default.

## Ports checked

| Port | Common service |
|---:|---|
| 21 | FTP |
| 22 | SSH |
| 23 | Telnet |
| 25 | SMTP |
| 53 | DNS |
| 80 | HTTP |
| 110 | POP3 |
| 139 | NetBIOS |
| 143 | IMAP |
| 443 | HTTPS |
| 445 | SMB |
| 3306 | MySQL |
| 3389 | RDP |
| 5432 | PostgreSQL |
| 5900 | VNC |
| 8080 | HTTP alternate |
| 8443 | HTTPS alternate |

These are common port/service associations, not verified service fingerprints.

## Understanding the results

- **open**: a TCP connection was established.
- **closed_or_filtered**: the connection did not succeed before the timeout. This tool cannot distinguish a closed port from a filtered or unreachable port.

ZeroScanner performs basic TCP connect checks. It is **not a full Nmap replacement** and does not perform UDP scanning, OS detection, service-version detection, host discovery, or vulnerability testing.

## Example report files

```text
ZeroScanner-reports/
├── ZeroScanner_192_168_1_10_20261220_120000.txt
└── ZeroScanner_192_168_1_10_20261220_120000.csv
```

The timestamp in actual filenames will reflect the time the scan runs.

## Safety and scope

ZeroScanner intentionally accepts only a single RFC1918 private IPv4 address:

- `10.0.0.0/8`
- `172.16.0.0/12`
- `192.168.0.0/16`

This restriction is a guardrail, not proof that you have permission. Only scan devices and networks you own or are explicitly authorized to test. Do not use the tool to probe public systems or networks belonging to others.

## Roadmap

- [x] v1.0 — Basic TCP checks and text report
- [x] v2.0 — Terminal styling, progress display, CSV export, configurable timeout
- [ ] v2.1 — Automated tests and improved error handling
- [ ] v2.2 — Optional user-defined port list with strict validation
- [ ] v3.0 — Additional authorized-lab diagnostics

## Contributing

Bug reports and improvements are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Released under the MIT License. See [LICENSE](LICENSE).
