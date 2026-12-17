#!/usr/bin/env bash
# Installs Ivy for this user only: ~/.local/share/ivy-game, the `ivy` command
# in ~/.local/bin and an entry in the application menu. It installs whatever
# the computer is missing itself (asking once for your password).
#   ./install.sh            install, or repair and update an install
#   ./install.sh --small    her small mind (about 3 GB, runs on almost any PC)
#   ./install.sh --big      her big mind (about 8 GB, better spoken, wants a good graphics card)
#   ./install.sh --no-ai    no AI download (she uses an Ollama you run yourself, or simple lines)
#   ./install.sh --yes      ask nothing: take the usual answers
#   ./install.sh --update   only refresh the game's files (what `ivy` runs when there's an update)
#   ./install.sh --remove   remove Ivy (asks whether to erase her save too)
#   ./install.sh --label    only look up which build number this version is (the launcher uses it)
# Or with nothing downloaded first:
#   curl -fsSL https://raw.githubusercontent.com/LusciousLuchs/Project-Ivy/main/install.sh | bash
set -euo pipefail
{ # read to the end before running anything (it may be piped in)

SMALL_MODEL="gemma3:4b"
BIG_MODEL="gemma3:12b"
OLD_BIG="mistral-nemo"     # the big mind before; moved on to BIG_MODEL (the same one the game and Windows use)
OLD_SMALL="llama3.2:3b"   # the small mind before; moved on to SMALL_MODEL
PUBLIC_REPO="https://github.com/LusciousLuchs/Project-Ivy.git"
REPO_URL="${IVY_REPO:-$PUBLIC_REPO}"
GODOT_VER="4.7.2-stable"   # the engine the game runs on (downloaded into the game's folder)
GODOT_URL="${IVY_GODOT_BASE:-https://github.com/godotengine/godot/releases/download}"
BRANCH="main"

SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
DEST="$DATA/ivy-game"
BIN="$HOME/.local/bin"
APPS="$DATA/applications"
OLLAMA_URL="${IVY_OLLAMA_BASE:-https://ollama.com/download}"

BRAIN=""; AI=1; UPDATE=0; REMOVE=0; YES=0; LABEL=0
for a in "$@"; do
  case "$a" in
    --small) BRAIN="$SMALL_MODEL" ;;
    --big) BRAIN="$BIG_MODEL" ;;
    --no-ai) AI=0 ;;
    --yes|-y) YES=1 ;;
    --update) UPDATE=1; AI=0; YES=1 ;;
    --remove|--uninstall) REMOVE=1 ;;
    --label) LABEL=1 ;;
    *) echo "Unknown option: $a (see the top of install.sh)"; exit 1 ;;
  esac
done

# ---------------------------------------------------------------- talking
if [[ -t 1 ]]; then B=$'\e[1m'; D=$'\e[2m'; P=$'\e[35m'; G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; N=$'\e[0m'
else B=""; D=""; P=""; G=""; R=""; Y=""; N=""; fi
STEP=0; STEPS=5
step() { STEP=$((STEP + 1)); [[ $UPDATE == 1 ]] || printf '\n%s[%d/%d] %s%s\n' "$P$B" "$STEP" "$STEPS" "$1" "$N"; }
say()  { [[ $UPDATE == 1 ]] || printf '      %s\n' "$*"; }
ok()   { [[ $UPDATE == 1 ]] || printf '      %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '      %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '\n%s%s%s\n' "$R$B" "$*" "$N"; exit 1; }

# Questions come from the keyboard even when this script is piped in.
TTY=""
if [[ $YES == 0 ]] && { exec 3</dev/tty; } 2>/dev/null; then TTY=3; fi
ask() {  # ask "question" y|n (the usual answer) -> 0 for yes
  local def="$2" a=""
  if [[ -z "$TTY" ]]; then [[ "$def" == y ]]; return; fi
  if [[ "$def" == y ]]; then printf '      %s [Y/n] ' "$1"; else printf '      %s [y/N] ' "$1"; fi
  read -r a <&3 || a=""
  a="${a,,}"; [[ -z "$a" ]] && a="$def"
  [[ "$a" == y* ]]
}
pick() {  # pick "question" usual -> the answer
  local a=""
  if [[ -z "$TTY" ]]; then echo "$2"; return; fi
  printf '      %s [%s] ' "$1" "$2" >&2
  read -r a <&3 || a=""
  echo "${a:-$2}"
}
GET=""; SERVE=""
cleanup() {
  if [[ -n "$SERVE" ]]; then kill "$SERVE" 2>/dev/null || true; fi
  if [[ -n "$GET" ]]; then rm -rf -- "$GET"; fi
}
trap cleanup EXIT
gb() { awk -v k="$1" 'BEGIN { printf "%.1f GB", k / 1048576 }'; }   # KB -> "1.2 GB"

# ---------------------------------------------------------------- the build number
# Build numbers come from the Windows builds on GitHub (releases build-<n>, each with a build.json naming its
# commit). This version gets the number of the build made from the same commit; if there's none yet (it's being
# built right now), the newest number with a + after it, and the launcher looks again next time.
RELEASES_API="${IVY_RELEASES_API:-https://api.github.com/repos/LusciousLuchs/Project-Ivy/releases?per_page=10}"
label_build() {
  [[ -n "${VER:-}" && -d "$DEST/haven/data" ]] || return 0
  timeout 40 python3 - "$VER" "$DEST/haven/data/build.json" "$GODOT_VER" "$RELEASES_API" <<'PY' >/dev/null 2>&1 || true
import json, sys, urllib.request
ver, out, eng, api = sys.argv[1:5]
def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "ivy-installer", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read().decode("utf-8"))
builds = []
for r in get(api):
    tag = str(r.get("tag_name", ""))
    if tag.startswith("build-") and tag[6:].isdigit():
        url = next((a.get("browser_download_url") for a in r.get("assets", []) if a.get("name") == "build.json"), None)
        builds.append((int(tag[6:]), url))
if not builds: sys.exit(0)
builds.sort(reverse=True)
n, newer = builds[0][0], True
for b, url in builds:
    try:
        if url and str(get(url).get("commit", "")) == ver[:7]:
            n, newer = b, False
            break
    except Exception:
        pass
with open(out, "w") as f:
    json.dump({"build": n, "engine": eng.replace("-", "."), "commit": ver[:7], "os": "linux", "newer": newer}, f)
PY
}

if [[ $LABEL == 1 ]]; then   # the launcher, when the version it has wasn't built yet last time
  VER="$(cat "$DEST/version" 2>/dev/null || true)"
  label_build
  exit 0
fi

# ---------------------------------------------------------------- removing
PATH_MARK="# added by Ivy's installer"
unpath() {
  local f
  for f in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [[ -f "$f" ]] && grep -qF "$PATH_MARK" "$f"; then sed -i "/$PATH_MARK/d" "$f"; fi
  done
  rm -f -- "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/ivy-path.fish"
}

if [[ $REMOVE == 1 ]]; then
  printf '%sRemoving Ivy%s\n' "$B" "$N"
  ERASE=0
  if [[ -d "$DATA/ivy" ]] && ask "Erase her save too (her memory of you, everything)?" n; then ERASE=1; fi
  if [[ $ERASE == 1 && -f "$DEST/ivy.py" ]]; then
    python3 "$DEST/ivy.py" reset <&"${TTY:-0}" || true
  fi
  if [[ $ERASE == 1 ]]; then rm -rf -- "$DATA/ivy-haven"; fi   # the new version's save
  rm -rf -- "$DEST"
  rm -f -- "$BIN/ivy" "$APPS/ivy.desktop"
  unpath
  echo "Ivy's program was removed."
  if [[ -d "$DATA/ivy" || -d "$DATA/ivy-haven" ]]; then echo "Her save is still there. Install her again and she'll remember."; fi
  exit 0
fi

if [[ $UPDATE == 0 ]]; then
  printf '%sInstalling Ivy%s %s(only for you: everything goes in your home folder, except packages the computer is missing)%s\n' "$P$B" "$N" "$D" "$N"
fi
if [[ $AI == 0 ]]; then STEPS=4; fi

# ---------------------------------------------------------------- 1. what the computer needs
step "Checking this computer"
CHROMES=(chromium chromium-browser google-chrome-stable google-chrome brave brave-browser vivaldi-stable microsoft-edge-stable thorium-browser)
have_browser() {
  local c; for c in "${CHROMES[@]}" firefox librewolf; do command -v "$c" >/dev/null && return 0; done; return 1
}
PM=""
for p in pacman apt-get dnf zypper; do if command -v $p >/dev/null; then PM=$p; break; fi; done

pkg() {  # pkg <need> -> this system's name for it
  case "$PM:$1" in
    pacman:python) echo python ;;
    pacman:crypto) echo python-cryptography ;;
    *:python) echo python3 ;;
    *:crypto) echo python3-cryptography ;;
    *:browser) echo chromium ;;
    *:*) echo "$1" ;;
  esac
}
NEED=()
if [[ $UPDATE == 0 ]]; then   # an update never stops over these: only the older browser version needs them
  if ! command -v python3 >/dev/null; then NEED+=(python crypto)
  elif ! python3 -c "import cryptography" 2>/dev/null; then NEED+=(crypto); fi
  command -v curl >/dev/null || NEED+=(curl)
  command -v git >/dev/null || NEED+=(git)
  if [[ $AI == 1 ]] && ! command -v zstd >/dev/null; then NEED+=(zstd); fi
  command -v unzip >/dev/null || NEED+=(unzip)
fi

if (( ${#NEED[@]} )); then
  PKGS=(); for n in "${NEED[@]}"; do PKGS+=("$(pkg "$n")"); done
  [[ $UPDATE == 1 ]] && die "Ivy needs: ${PKGS[*]}. Run the installer again."
  say "Missing: ${B}${PKGS[*]}${N}"
  case "$PM" in
    pacman) CMD=(sudo pacman -S --needed --noconfirm "${PKGS[@]}") ;;
    apt-get) CMD=(sudo sh -c "apt-get update -qq && apt-get install -y ${PKGS[*]}") ;;
    dnf) CMD=(sudo dnf install -y "${PKGS[@]}") ;;
    zypper) CMD=(sudo zypper --non-interactive install "${PKGS[@]}") ;;
    *) die "Install these with your package manager, then run this again: ${PKGS[*]}" ;;
  esac
  if ask "Install them now? (asks for your password)" y; then
    "${CMD[@]}" <&"${TTY:-0}" || die "That didn't install. Install them yourself, then run this again: ${PKGS[*]}"
  else
    die "Ivy can't run without them: ${PKGS[*]}"
  fi
  python3 -c "import cryptography" 2>/dev/null || die "Python's cryptography still isn't there; install it, then run this again."
fi
ok "Everything she needs is here"

if [[ $UPDATE == 0 && -e /usr/local/bin/ivy ]] && ! grep -q "ivy-game" /usr/local/bin/ivy 2>/dev/null; then
  warn "An old Ivy (the terminal version) is in /usr/local/bin and would start instead of this one."
  if ask "Remove the old one? (asks for your password)" y; then
    timeout 10 /usr/local/bin/ivy unhaunt >/dev/null 2>&1 </dev/null || true
    if sudo rm -f /usr/local/bin/ivy <&"${TTY:-0}"; then ok "Old Ivy removed"; else warn "Couldn't remove it: sudo rm /usr/local/bin/ivy"; fi
  fi
fi

# ---------------------------------------------------------------- 2. the game
step "Copying the game"
if [[ ! -f "$SRC/ivy.py" || ! -d "$SRC/game" || ! -d "$SRC/godot" ]]; then   # run on its own: fetch the rest
  say "Downloading Ivy..."
  GET="$(mktemp -d)"
  GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 --branch "$BRANCH" "$REPO_URL" "$GET/ivy" </dev/null \
    || die "Couldn't download Ivy from GitHub. Check the connection and try again."
  SRC="$GET/ivy"
fi
mkdir -p "$DEST" "$BIN" "$APPS"
rm -rf -- "$DEST/game.new"
cp -r "$SRC/game" "$DEST/game.new"
rm -rf -- "$DEST/game"
mv -- "$DEST/game.new" "$DEST/game"
rm -rf -- "$DEST/haven.new"
cp -r "$SRC/godot" "$DEST/haven.new"
if [[ -d "$DEST/haven/.godot" ]]; then cp -r "$DEST/haven/.godot" "$DEST/haven.new/.godot"; fi   # keep what was imported
rm -rf -- "$DEST/haven"
mv -- "$DEST/haven.new" "$DEST/haven"
install -m 0755 "$SRC/ivy.py" "$DEST/ivy.py.new" && mv -f -- "$DEST/ivy.py.new" "$DEST/ivy.py"
if ! [[ "$SRC/install.sh" -ef "$DEST/install.sh" ]]; then
  install -m 0755 "$SRC/install.sh" "$DEST/install.sh.new" && mv -f -- "$DEST/install.sh.new" "$DEST/install.sh"
fi

# Which version this is, and where updates come from (a clone's own address may carry a sign-in).
VER="${IVY_VERSION:-}"
if [[ -z "$VER" ]] && command -v git >/dev/null && git -C "$SRC" rev-parse --git-dir >/dev/null 2>&1; then
  VER="$(git -C "$SRC" rev-parse HEAD)"
  U="$(git -C "$SRC" remote get-url origin 2>/dev/null || true)"
  if [[ "${U,,}" == *github.com*project-ivy* ]]; then (umask 077; echo "$U" > "$DEST/repo"); fi
fi
if [[ -n "$VER" ]]; then echo "$VER" > "$DEST/version"; fi

# The engine: Godot, the official build, kept in the game's folder.
GODOT="$DEST/engine/godot"
case "$(uname -m)" in
  x86_64) GARCH=x86_64 ;;
  aarch64|arm64) GARCH=arm64 ;;
  *) die "Ivy's engine has no build for this kind of computer ($(uname -m))." ;;
esac
if [[ ! -x "$GODOT" || "$(cat "$DEST/engine/version" 2>/dev/null)" != "$GODOT_VER" ]]; then
  [[ $UPDATE == 1 ]] && echo "Downloading Ivy's engine (Godot $GODOT_VER, about 80 MB)..."
  say "Downloading Ivy's engine (Godot $GODOT_VER, about 80 MB)..."
  mkdir -p "$DEST/downloads"
  Z="$DEST/downloads/godot-$GODOT_VER.zip"
  i=0
  until curl --fail --location --show-error --progress-bar --continue-at - -o "$Z" "$GODOT_URL/$GODOT_VER/Godot_v${GODOT_VER}_linux.$GARCH.zip"; do
    i=$((i + 1)); [[ $i -ge 4 ]] && die "The engine didn't download. Check the connection and run this again."
    sleep $((i * 2))
  done
  rm -rf -- "$DEST/engine.part"; mkdir -p "$DEST/engine.part"
  unzip -q -o "$Z" -d "$DEST/engine.part" || { rm -f -- "$Z"; die "The engine's download was damaged; run this again."; }
  mv -- "$DEST/engine.part/Godot_v${GODOT_VER}_linux.$GARCH" "$DEST/engine.part/godot"
  chmod 0755 "$DEST/engine.part/godot"
  echo "$GODOT_VER" > "$DEST/engine.part/version"
  rm -rf -- "$DEST/engine"; mv -- "$DEST/engine.part" "$DEST/engine"
  rm -f -- "$Z"; rmdir "$DEST/downloads" 2>/dev/null || true
  rm -rf -- "$DEST/haven/.godot"   # a new engine imports afresh
fi
# Prepare the game's pictures and sounds for the engine (once per version; quick).
"$GODOT" --headless --path "$DEST/haven" --import >"$DEST/import.log" 2>&1 </dev/null \
  || warn "The engine had trouble preparing the game (see $DEST/import.log); it will try again when it starts."
[[ -f "$DEST/repo" ]] || echo "$REPO_URL" > "$DEST/repo"
label_build
# the old updater kept a copy of the repository; not needed (unless that copy is running this)
if ! [[ "$SRC" -ef "$DEST/src" ]]; then rm -rf -- "$DEST/src"; fi
BUILD_N="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("build %d%s" % (d["build"], "+" if d.get("newer") else ""))' "$DEST/haven/data/build.json" 2>/dev/null || true)"
ok "Ivy ${BUILD_N:-${VER:0:7}}"

# ---------------------------------------------------------------- 3. her own AI
# Ollama goes into the game's folder (no system service); the game starts it
# privately while you play and stops it when you quit.
OLLAMA="$DEST/ollama/bin/ollama"
DL="$DEST/downloads"

has_amd_gpu() {
  local v
  for v in /sys/class/drm/card*/device/vendor; do
    [[ -r "$v" && "$(cat "$v")" == "0x1002" ]] && return 0
  done
  return 1
}
size_kb() {  # size_kb url -> its download size in KB (0 if it can't be reached)
  curl -sfIL "$1" 2>/dev/null | tr -d '\r' | awk 'tolower($1) == "content-length:" { n = $2 } END { printf "%d", n / 1024 }'
}
grab() {  # grab url file: downloads, carrying on from where an earlier try stopped
  [[ -f "$2.done" ]] && return 0
  local i
  for i in 1 2 3 4; do
    if curl --fail --location --show-error --progress-bar --continue-at - -o "$2" "$1"; then
      touch "$2.done"; return 0
    fi
    if [[ $i == 2 ]]; then rm -f -- "$2"; fi   # a server that won't carry on: once from the start
    sleep $((i * 2))
  done
  return 1
}

ARCH=""
if [[ $AI == 1 ]]; then
  case "$(uname -m)" in
    x86_64) ARCH=amd64 ;;
    aarch64|arm64) ARCH=arm64 ;;
  esac
  if [[ -z "$ARCH" ]]; then
    step "Her mind"
    warn "Her AI can't run on this kind of computer ($(uname -m)); she'll use simple lines."
    AI=0
  fi
fi

if [[ $AI == 1 ]]; then
  step "Her mind (an AI that runs on this computer, nothing goes online)"
  OLD_BRAIN="$(cat "$DEST/brain" 2>/dev/null || true)"
  if [[ -z "$BRAIN" ]]; then
    BRAIN="$OLD_BRAIN"
    if [[ "$BRAIN" == "$OLD_SMALL" ]]; then BRAIN="$SMALL_MODEL"; fi   # the old small mind: the newer one
    if [[ "$BRAIN" == "$OLD_BIG" ]]; then BRAIN="$BIG_MODEL"; fi       # likewise the old big one
  fi
  if [[ -z "$BRAIN" ]]; then
    BRAIN="$SMALL_MODEL"
    if [[ -n "$TTY" ]]; then
      say "1) Small: about 3 GB, quick on almost any PC ${D}(recommended)${N}"
      say "2) Big:   about 8 GB, better at staying in character, wants a good graphics card"
      if [[ "$(pick "Which mind should she have?" 1)" == 2 ]]; then BRAIN="$BIG_MODEL"; fi
    fi
  fi

  ENGINE=""; ROCM=""; NEED_KB=0
  if [[ ! -x "$OLLAMA" ]]; then
    for ext in tar.zst tgz; do
      u="$OLLAMA_URL/ollama-linux-$ARCH.$ext"
      k="$(size_kb "$u")"
      if [[ "$k" -gt 0 ]]; then ENGINE="$u"; NEED_KB=$((k * 3)); break; fi
    done
    [[ -n "$ENGINE" ]] || die "Couldn't reach ollama.com to download her AI. Check the connection and run this again (or add --no-ai)."
    if [[ $ARCH == amd64 ]] && has_amd_gpu && ! command -v nvidia-smi >/dev/null; then
      ROCM="$OLLAMA_URL/ollama-linux-amd64-rocm.${ENGINE##*ollama-linux-amd64.}"
      k="$(size_kb "$ROCM")"; NEED_KB=$((NEED_KB + k * 3))
    fi
  fi
  case "$BRAIN" in "$BIG_MODEL") MIND_KB=8400000 ;; "$SMALL_MODEL") MIND_KB=3500000 ;; *) MIND_KB=5000000 ;; esac
  [[ "$BRAIN" == "$OLD_BRAIN" ]] || NEED_KB=$((NEED_KB + MIND_KB))
  FREE_KB="$(df -Pk "$DEST" | awk 'NR == 2 { print $4 }')"
  if (( NEED_KB + 500000 > FREE_KB )); then
    warn "Her AI needs about $(gb $((NEED_KB + 500000))) free, and there's $(gb "$FREE_KB") here."
    if [[ "$BRAIN" == "$BIG_MODEL" ]] && (( NEED_KB - MIND_KB + 4000000 <= FREE_KB )) && ask "Give her the small mind instead?" y; then
      BRAIN="$SMALL_MODEL"
    else
      die "Free some space and run this again, or install without her AI: --no-ai"
    fi
  fi
  ok "$([[ "$BRAIN" == "$BIG_MODEL" ]] && echo Big || echo Small) mind ($BRAIN), $(gb "$FREE_KB") free"

  if [[ -n "$ENGINE" ]]; then
    say "Downloading her AI engine (Ollama). If it stops, run this again: it carries on where it was."
    mkdir -p "$DL"
    grab "$ENGINE" "$DL/engine.${ENGINE##*.}" || die "The download didn't finish. Run this again to carry on."
    if [[ -n "$ROCM" ]]; then
      say "AMD graphics found: downloading its support too..."
      grab "$ROCM" "$DL/rocm.${ROCM##*.}" || { warn "That part didn't download; her AI will use the processor."; ROCM=""; }
    fi
    say "Unpacking..."
    rm -rf -- "$DEST/ollama.part"; mkdir -p "$DEST/ollama.part"
    unpack() { if [[ "$1" == *.zst ]]; then zstd -dcq "$1" | tar -xf - -C "$DEST/ollama.part"; else tar -xzf "$1" -C "$DEST/ollama.part"; fi; }
    unpack "$DL/engine.${ENGINE##*.}" || { rm -rf -- "$DL" "$DEST/ollama.part"; die "Her AI engine's download was damaged; run this again to download it afresh."; }
    if [[ -n "$ROCM" ]]; then unpack "$DL/rocm.${ROCM##*.}" || warn "The AMD support didn't unpack; her AI will use the processor."; fi
    rm -rf -- "$DEST/ollama"; mv -- "$DEST/ollama.part" "$DEST/ollama"
    rm -rf -- "$DL"
    ok "AI engine ready"
  else
    ok "AI engine already here"
  fi

  say "Downloading her mind ($BRAIN). This also carries on where it stopped."
  PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
  mkdir -p "$DEST/ollama-home" "$DEST/models"
  export OLLAMA_HOST="127.0.0.1:$PORT" OLLAMA_MODELS="$DEST/models"
  HOME="$DEST/ollama-home" "$OLLAMA" serve >"$DEST/ollama-home/install.log" 2>&1 &
  SERVE=$!
  for _ in $(seq 1 80); do
    curl --silent --fail "http://127.0.0.1:$PORT/api/version" >/dev/null 2>&1 && break
    kill -0 $SERVE 2>/dev/null || break
    sleep 0.25
  done
  MIND_OK=0
  for _ in 1 2 3; do
    if HOME="$DEST/ollama-home" "$OLLAMA" pull "$BRAIN"; then MIND_OK=1; break; fi
    sleep 3
  done
  if [[ $MIND_OK == 1 ]]; then
    echo "$BRAIN" > "$DEST/brain"
    if [[ -n "$OLD_BRAIN" && "$OLD_BRAIN" != "$BRAIN" ]]; then   # the mind she had before: free its space
      if HOME="$DEST/ollama-home" "$OLLAMA" rm "$OLD_BRAIN" >/dev/null 2>&1; then say "Removed her old mind ($OLD_BRAIN)."; fi
    fi
    ok "Her mind is ready"
  else
    warn "Her mind didn't download. She'll use simple lines until you run this again."
  fi
  kill $SERVE 2>/dev/null || true
  wait $SERVE 2>/dev/null || true
  SERVE=""
  unset OLLAMA_HOST OLLAMA_MODELS
fi

# ---------------------------------------------------------------- 4. the ivy command
step "Adding Ivy to your applications"
cat > "$BIN/ivy.new" <<EOF
#!/bin/sh
# ivy-game launcher: playing runs in the background (her window is the game).
# Each start checks GitHub for a newer version first (IVY_NO_UPDATE=1 skips it).
#   ivy             play
#   ivy update      check for an update now
#   ivy uninstall   remove Ivy
#   ivy web         the older version, in a browser window (reset, memory, security, ai: its commands)
DEST="$DEST"
GAME="\$DEST/ivy.py"
GODOT="\$DEST/engine/godot"
LOG="\${XDG_CACHE_HOME:-\$HOME/.cache}/ivy/ivy.log"

ULOG="\${XDG_CACHE_HOME:-\$HOME/.cache}/ivy/update.log"
failed() {  # failed <why>: said in the terminal, in the log and as a desktop note
  echo "\$1"
  echo "\$(date '+%F %T') \$1" >>"\$ULOG"
  command -v notify-send >/dev/null && notify-send -a Ivy "Ivy couldn't update" "\$1 (details: \$ULOG)" 2>/dev/null
  return 0
}

update() {  # update [loud]
  mkdir -p "\$(dirname "\$ULOG")"
  command -v git >/dev/null || { failed "Updates need git: install it with your package manager."; return 0; }
  export GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes"
  latest=""
  # the address it was installed from first, then the public one (a saved address can carry an old sign-in)
  for repo in "\$(cat "\$DEST/repo" 2>/dev/null)" "$PUBLIC_REPO"; do
    [ -z "\$repo" ] && continue
    latest=\$(timeout 20 git ls-remote "\$repo" refs/heads/$BRANCH 2>>"\$ULOG" | cut -f1)
    [ -n "\$latest" ] && break
  done
  if [ -z "\$latest" ]; then
    [ -n "\$1" ] && echo "Couldn't check for updates (no connection?)."
    echo "\$(date '+%F %T') couldn't reach GitHub" >>"\$ULOG"
    return 0
  fi
  if [ "\$latest" = "\$(cat "\$DEST/version" 2>/dev/null)" ]; then
    if grep -q '"newer": true' "\$DEST/haven/data/build.json" 2>/dev/null; then   # its build number wasn't out yet
      timeout 45 bash "\$DEST/install.sh" --label >/dev/null 2>&1
    fi
    [ -n "\$1" ] && echo "Ivy is up to date."
    return 0
  fi
  echo "Updating Ivy..."
  rm -rf "\$DEST/update"
  echo "\$(date '+%F %T') updating to \$latest from \$repo" | sed -E 's#://[^/@]*@#://#' >>"\$ULOG"
  if ! timeout 300 git clone -q --depth 1 --branch $BRANCH "\$repo" "\$DEST/update" >>"\$ULOG" 2>&1; then
    failed "The update didn't download; starting the version you have."
  elif ! bash "\$DEST/update/install.sh" --update >>"\$ULOG" 2>&1; then
    failed "The update didn't install; starting the version you have."
  else
    what=\$(git -C "\$DEST/update" log -1 --format=%s)
    echo "Ivy was updated: \$what"
    command -v notify-send >/dev/null && notify-send -a Ivy "Ivy was updated" "\$what" 2>/dev/null
  fi
  rm -rf "\$DEST/update"
}

case "\${1:-}" in
  update) update loud; exit 0 ;;
  uninstall|remove) exec bash "\$DEST/install.sh" --remove ;;
  web) shift; set -- "\$@" ;;
  ""|play|--fullscreen)
    [ -z "\$IVY_NO_UPDATE" ] && update
    mkdir -p "\$(dirname "\$LOG")"
    full=""; [ "\${1:-}" = "--fullscreen" ] && full="--fullscreen"
    setsid "\$GODOT" --path "\$DEST/haven" \$full >"\$LOG" 2>&1 </dev/null &
    [ -t 1 ] && echo "Ivy is opening in her own window. You can close this terminal."
    exit 0 ;;
esac
detach=0
case "\${1:-}" in ""|play|--fullscreen|--model|--model=*) detach=1 ;; esac
for a in "\$@"; do case "\$a" in --here|--no-browser) detach=0 ;; esac; done
[ "\$detach" = 1 ] && [ -z "\$IVY_NO_UPDATE" ] && update
if [ "\$detach" = 1 ]; then
  mkdir -p "\$(dirname "\$LOG")"
  setsid python3 "\$GAME" "\$@" >"\$LOG" 2>&1 </dev/null &
  [ -t 1 ] && echo "Ivy is opening in her own window. You can close this terminal."
  exit 0
fi
exec python3 "\$GAME" "\$@"
EOF
chmod 0755 "$BIN/ivy.new"
mv -f -- "$BIN/ivy.new" "$BIN/ivy"   # replaced in one step: a running launcher keeps its old copy

cat > "$APPS/ivy.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Ivy
Comment=A companion who lives in a pretend computer
Exec=$BIN/ivy
Icon=$DEST/haven/icon.svg
Terminal=false
Categories=Game;
EOF
if command -v update-desktop-database >/dev/null; then update-desktop-database -q "$APPS" 2>/dev/null || true; fi

[[ $UPDATE == 1 ]] && exit 0
ok "In your application menu as Ivy"

# Typing `ivy` in a terminal: ~/.local/bin has to be on the PATH, ahead of any other Ivy.
case ":$PATH:" in
  *":$BIN:"*)
    FOUND="$(command -v ivy 2>/dev/null || true)"
    if [[ -n "$FOUND" && "$FOUND" != "$BIN/ivy" ]]; then
      warn "Typing 'ivy' runs another Ivy at $FOUND, not this one. Remove it: sudo rm $FOUND"
    fi ;;
  *)
    case "$(basename "${SHELL:-bash}")" in
      fish) mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d"
            echo "fish_add_path -gP \$HOME/.local/bin  $PATH_MARK" > "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/ivy-path.fish" ;;
      zsh)  echo "export PATH=\"\$HOME/.local/bin:\$PATH\"  $PATH_MARK" >> "$HOME/.zshrc" ;;
      *)    echo "export PATH=\"\$HOME/.local/bin:\$PATH\"  $PATH_MARK" >> "$HOME/.bashrc" ;;
    esac
    ok "The ivy command works in new terminals" ;;
esac

# ---------------------------------------------------------------- 5. updates
step "Updates"
if GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes" timeout 20 \
     git ls-remote "$(cat "$DEST/repo")" "refs/heads/$BRANCH" >/dev/null 2>&1; then
  ok "Ivy checks for a newer version each time she starts"
else
  warn "Couldn't reach Ivy's updates on GitHub (offline, or the project needs you signed in)."
  say "She'll try again each time she starts; 'ivy update' checks by hand."
fi

printf '\n%sIvy is installed.%s Start her from the application menu, or type: %sivy%s\n' "$P$B" "$N" "$B" "$N"
say "${D}Remove her any time with: ivy uninstall${N}"
if [[ -n "$TTY" && -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]] && ask "Start Ivy now?" y; then
  IVY_NO_UPDATE=1 "$BIN/ivy" >/dev/null
fi
exit 0
}
