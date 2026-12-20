#!/usr/bin/env bash
# ZeroScanner v2.0
# Authorized-use network diagnostics for a single RFC1918 private IPv4 host.
# TCP connect checks only. No subnet sweeps, stealth features, or public targets.

set -u
VERSION="2.0"
CONNECT_TIMEOUT=1
DEFAULT_PORTS=(21 22 23 25 53 80 110 139 143 443 445 3306 3389 5432 5900 8080 8443)

if [[ -t 1 ]]; then
  RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
  BLUE=$'\033[0;34m'; CYAN=$'\033[0;36m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
else
  RED=""; GREEN=""; YELLOW=""; BLUE=""; CYAN=""; BOLD=""; RESET=""
fi

declare -A SERVICES=(
  [21]="FTP" [22]="SSH" [23]="Telnet" [25]="SMTP"
  [53]="DNS" [80]="HTTP" [110]="POP3" [139]="NetBIOS"
  [143]="IMAP" [443]="HTTPS" [445]="SMB" [3306]="MySQL"
  [3389]="RDP" [5432]="PostgreSQL" [5900]="VNC"
  [8080]="HTTP-alt" [8443]="HTTPS-alt"
)

usage() {
  cat <<'HELP'
ZeroScanner v2.0 - private-host TCP diagnostics

Usage:
  ./ZeroScanner.sh [options] PRIVATE_IPV4

Options:
  -h, --help        Show this help
  -o, --output DIR  Output directory (default: ./ZeroScanner-reports)
  --timeout SEC     Connection timeout (default: 1; range: 1-5)

Example:
  ./ZeroScanner.sh --output ./reports 192.168.1.10

Scope:
  Only one RFC1918 private IPv4 host is accepted.
  Scan only systems and networks you own or have explicit permission to test.
HELP
}

banner() {
  printf '%s\n' "${CYAN}${BOLD}"
  cat <<'ART'
 _______________  ____________  _____________
 \____    /      \ \__    ___/  \_   _____/
   /     /   |   \  |    |      |    __)
  /     /    |    \ |    |      |     \
 /_______ \____|__ / |____|      \___  /
         \/       \/                 \/
ART
  printf '%sZeroScanner v%s | Private Network Diagnostics%s\n\n' "$BOLD" "$VERSION" "$RESET"
}

is_private_ipv4() {
  local ip="$1" a b c d octet
  [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || return 1
  IFS='.' read -r a b c d <<< "$ip"
  for octet in "$a" "$b" "$c" "$d"; do
    [[ "$octet" =~ ^[0-9]+$ ]] || return 1
    (( 10#$octet <= 255 )) || return 1
  done
  (( 10#$a == 10 )) && return 0
  (( 10#$a == 172 && 10#$b >= 16 && 10#$b <= 31 )) && return 0
  (( 10#$a == 192 && 10#$b == 168 )) && return 0
  return 1
}

csv_escape() {
  local s="${1//\"/\"\"}"
  printf '"%s"' "$s"
}

TARGET=""
OUTDIR="./ZeroScanner-reports"
while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -o|--output)
      (($# >= 2)) || { echo "[!] --output requires a directory"; exit 2; }
      OUTDIR="$2"; shift 2 ;;
    --timeout)
      (($# >= 2)) || { echo "[!] --timeout requires seconds"; exit 2; }
      [[ "$2" =~ ^[1-5]$ ]] || { echo "[!] Timeout must be 1-5 seconds"; exit 2; }
      CONNECT_TIMEOUT="$2"; shift 2 ;;
    -*)
      echo "[!] Unknown option: $1"; usage; exit 2 ;;
    *)
      [[ -z "$TARGET" ]] || { echo "[!] Supply only one target."; exit 2; }
      TARGET="$1"; shift ;;
  esac
done

banner
if [[ -z "$TARGET" ]]; then
  read -r -p "Private target IPv4 address: " TARGET
fi

if ! is_private_ipv4 "$TARGET"; then
  echo "${RED}[!] Target rejected.${RESET}"
  echo "    Enter one RFC1918 private IPv4 address (10/8, 172.16/12, or 192.168/16)."
  exit 1
fi

if ! command -v timeout >/dev/null 2>&1; then
  echo "[!] 'timeout' is required (provided by coreutils on Kali)."
  exit 1
fi

mkdir -p -- "$OUTDIR" || { echo "[!] Cannot create output directory: $OUTDIR"; exit 1; }
STAMP="$(date +%Y%m%d_%H%M%S)"
SAFE_TARGET="${TARGET//./_}"
TXT="$OUTDIR/ZeroScanner_${SAFE_TARGET}_${STAMP}.txt"
CSV="$OUTDIR/ZeroScanner_${SAFE_TARGET}_${STAMP}.csv"

TOTAL=${#DEFAULT_PORTS[@]}
OPEN_COUNT=0
CLOSED_COUNT=0
FAILED_COUNT=0
START_EPOCH=$(date +%s)

{
  echo "ZeroScanner v$VERSION"
  echo "Target: $TARGET"
  echo "Started: $(date)"
  echo "Method: TCP connect check"
  echo "Scope: one RFC1918 private IPv4 host"
  echo
  printf '%-10s %-18s %s\n' "PORT" "STATE" "SERVICE"
  printf '%-10s %-18s %s\n' "----" "-----" "-------"
} > "$TXT"

printf 'port,state,service\n' > "$CSV"

echo "${BLUE}[*] Target:${RESET} $TARGET"
echo "${BLUE}[*] Ports:${RESET} $TOTAL common TCP ports"
echo "${BLUE}[*] Timeout:${RESET} ${CONNECT_TIMEOUT}s per port"
echo "${BLUE}[*] Reports:${RESET} $OUTDIR"
echo

for i in "${!DEFAULT_PORTS[@]}"; do
  PORT="${DEFAULT_PORTS[$i]}"
  SERVICE="${SERVICES[$PORT]}"
  CURRENT=$((i + 1))

  if timeout "$CONNECT_TIMEOUT" bash -c ":</dev/tcp/$TARGET/$PORT" 2>/dev/null; then
    STATE="open"
    ((OPEN_COUNT+=1))
    COLOR="$GREEN"
  else
    STATE="closed_or_filtered"
    ((CLOSED_COUNT+=1))
    COLOR="$YELLOW"
  fi

  printf -v LINE '%-10s %-18s %s' "$PORT/tcp" "$STATE" "$SERVICE"
  printf '%s\n' "$LINE" >> "$TXT"
  {
    csv_escape "$PORT/tcp"; printf ','
    csv_escape "$STATE"; printf ','
    csv_escape "$SERVICE"; printf '\n'
  } >> "$CSV"

  PERCENT=$((CURRENT * 100 / TOTAL))
  FILLED=$((CURRENT * 20 / TOTAL))
  BAR=""
  for ((j=0; j<FILLED; j++)); do BAR+="#"; done
  for ((j=FILLED; j<20; j++)); do BAR+="-"; done

  printf '\r%s[%-20s] %3d%%  %2d/%d  %s%s' "$CYAN" "$BAR" "$PERCENT" "$CURRENT" "$TOTAL" "$RESET" ""
  printf '\n%s%s%s\n' "$COLOR" "$LINE" "$RESET"
done

END_EPOCH=$(date +%s)
DURATION=$((END_EPOCH - START_EPOCH))

{
  echo
  echo "Summary"
  echo "-------"
  echo "Open: $OPEN_COUNT"
  echo "Closed or filtered: $CLOSED_COUNT"
  echo "Duration: ${DURATION}s"
  echo "Finished: $(date)"
  echo
  echo "Interpretation: closed_or_filtered means the TCP connection did not succeed"
  echo "within the configured timeout; it does not distinguish closed from filtered."
  echo "ZeroScanner performs basic TCP connect checks and is not a full Nmap replacement."
} >> "$TXT"

echo
echo "${BOLD}========== SCAN SUMMARY ==========${RESET}"
printf '%sOpen ports: %s%d%s\n' "$GREEN" "$BOLD" "$OPEN_COUNT" "$RESET"
printf 'Closed/filtered: %d\n' "$CLOSED_COUNT"
printf 'Duration: %ds\n' "$DURATION"
echo
echo "${GREEN}[+] Text report:${RESET} $TXT"
echo "${GREEN}[+] CSV report: ${RESET} $CSV"
echo
echo "Only test systems and networks you own or have explicit permission to assess."
