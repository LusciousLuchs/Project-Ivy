#!/usr/bin/env bash
# Installs Ivy for this user only: ~/.local/share/ivy-game, the `ivy` command
# in ~/.local/bin and an entry in the application menu.
#   ./install.sh            install or update (downloads her own Ollama and model)
#   ./install.sh --small    her small mind (about 3 GB, runs on almost any PC)
#   ./install.sh --big      her big mind (about 7 GB, better spoken, wants a good graphics card)
#   ./install.sh --update   only refresh the game's files (what the ivy command runs when there's an update)
#   ./install.sh --no-ai    no AI download (she uses an Ollama you run yourself, or simple lines)
#   ./install.sh --remove   remove the program, her AI included (her save stays: `ivy reset` erases it)
set -euo pipefail

SMALL_MODEL="gemma3:4b"
BIG_MODEL="mistral-nemo"
OLD_SMALL="llama3.2:3b"   # the small mind before; moved on to SMALL_MODEL

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/ivy-game"
BIN="$HOME/.local/bin"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

BRAIN=""; AI=1; UPDATE=0
for a in "$@"; do
  case "$a" in
    --small) BRAIN="$SMALL_MODEL" ;;
    --big) BRAIN="$BIG_MODEL" ;;
    --no-ai) AI=0 ;;
    --update) UPDATE=1; AI=0 ;;
    --remove) ;;
    *) echo "Unknown option: $a (see the top of install.sh)"; exit 1 ;;
  esac
done

if [[ " $* " == *" --remove "* ]]; then
  rm -rf -- "$DEST"
  rm -f -- "$BIN/ivy" "$APPS/ivy.desktop"
  echo "Ivy's program was removed. Her save is still there (to erase it, run 'python3 ivy.py reset' from this folder)."
  exit 0
fi

command -v python3 >/dev/null || { echo "Needs python3 (sudo pacman -S python)."; exit 1; }
python3 -c "import cryptography" 2>/dev/null || { echo "Needs python-cryptography: sudo pacman -S python-cryptography"; exit 1; }
if ! command -v chromium >/dev/null && ! command -v google-chrome-stable >/dev/null && ! command -v brave >/dev/null \
   && ! command -v vivaldi-stable >/dev/null && ! command -v firefox >/dev/null; then
  echo "Note: no Chromium or Firefox found. Ivy opens in a browser window: sudo pacman -S chromium"
fi
command -v secret-tool >/dev/null || echo "Note: secret-tool (libsecret) not found, so the save's key is kept in a private file instead of your keyring."

if [[ -e /usr/local/bin/ivy ]] && ! grep -q "ivy-game" /usr/local/bin/ivy 2>/dev/null; then
  echo "Note: an older Ivy is installed at /usr/local/bin/ivy and will run instead of this one."
  echo "      Remove it first:  ivy unhaunt; sudo rm /usr/local/bin/ivy"
fi

mkdir -p "$DEST" "$BIN" "$APPS"
rm -rf -- "$DEST/game.new"
cp -r "$SRC/game" "$DEST/game.new"
rm -rf -- "$DEST/game"
mv -- "$DEST/game.new" "$DEST/game"
install -m 0755 "$SRC/ivy.py" "$DEST/ivy.py.new"
mv -f -- "$DEST/ivy.py.new" "$DEST/ivy.py"

# ---------------------------------------------------------------- updates
# The game keeps its own copy of this repository ($DEST/src) and the ivy
# command checks it against GitHub each time it starts.
if [[ $UPDATE == 0 && "$SRC" != "$DEST/src" ]]; then
  if command -v git >/dev/null && git -C "$SRC" rev-parse --git-dir >/dev/null 2>&1 \
     && URL="$(git -C "$SRC" remote get-url origin 2>/dev/null)" && [[ -n "$URL" ]]; then
    BRANCH="$(git -C "$SRC" rev-parse --abbrev-ref HEAD)"
    [[ "$BRANCH" == "HEAD" ]] && BRANCH=main
    rm -rf -- "$DEST/src"
    if git clone -q --branch "$BRANCH" "$SRC" "$DEST/src" 2>/dev/null; then
      git -C "$DEST/src" remote set-url origin "$URL"
      echo "Updates: on. Ivy checks for a newer version each time she starts."
    else
      echo "Updates: off (couldn't copy the repository)."
    fi
  else
    echo "Updates: off (this folder isn't a git clone of Ivy, or git isn't installed)."
  fi
fi

# ---------------------------------------------------------------- her own AI
# Ollama goes into the game's folder (no sudo, no system service); the game
# starts it privately while you play and stops it when you quit.
OLLAMA="$DEST/ollama/bin/ollama"

fetch() {  # fetch <name>: Ollama's own archive for this computer, into $DEST/ollama.part
  local base="https://ollama.com/download/$1"
  if curl --fail --silent --head --location "$base.tar.zst" >/dev/null 2>&1; then
    command -v zstd >/dev/null || { echo "Needs zstd to unpack her AI: sudo pacman -S zstd"; exit 1; }
    curl --fail --show-error --location --progress-bar "$base.tar.zst" | zstd -dq | tar -xf - -C "$DEST/ollama.part"
  else
    curl --fail --show-error --location --progress-bar "$base.tgz" | tar -xzf - -C "$DEST/ollama.part"
  fi
}

has_amd_gpu() {
  local v
  for v in /sys/class/drm/card*/device/vendor; do
    [[ -r "$v" && "$(cat "$v")" == "0x1002" ]] && return 0
  done
  return 1
}

if [[ $AI == 1 ]]; then
  case "$(uname -m)" in
    x86_64) ARCH=amd64 ;;
    aarch64|arm64) ARCH=arm64 ;;
    *) echo "Her AI can't be downloaded for this kind of computer ($(uname -m)); she'll use simple lines."; AI=0 ;;
  esac
fi

if [[ $AI == 1 ]]; then
  command -v curl >/dev/null || { echo "Needs curl: sudo pacman -S curl"; exit 1; }
  OLD_BRAIN="$(cat "$DEST/brain" 2>/dev/null || true)"
  if [[ -z "$BRAIN" ]]; then
    BRAIN="$OLD_BRAIN"
    # she had the old small mind: move her to the newer, smarter one
    [[ "$BRAIN" == "$OLD_SMALL" ]] && BRAIN="$SMALL_MODEL"
  fi
  if [[ -z "$BRAIN" ]]; then
    BRAIN="$SMALL_MODEL"
    if [[ -t 0 ]]; then
      echo
      echo "Ivy thinks with an AI that runs on this computer. Which mind should she have?"
      echo "  1) Small: about 3 GB, quick on almost any PC (recommended)"
      echo "  2) Big:   about 7 GB, better at staying in character, wants a good graphics card"
      read -r -p "Pick 1 or 2 [1]: " pick || pick=""
      [[ "$pick" == "2" ]] && BRAIN="$BIG_MODEL"
    fi
  fi

  if [[ ! -x "$OLLAMA" ]]; then
    echo
    echo "Downloading her AI engine (Ollama, about 1.6 GB)..."
    rm -rf -- "$DEST/ollama.part" "$DEST/ollama"
    mkdir -p "$DEST/ollama.part"
    if ! fetch "ollama-linux-$ARCH"; then
      rm -rf -- "$DEST/ollama.part"
      echo "The download didn't finish. Run ./install.sh again to retry."
      exit 1
    fi
    if [[ $ARCH == amd64 ]] && has_amd_gpu && ! command -v nvidia-smi >/dev/null; then
      echo "AMD graphics found: downloading its support too (about 1 GB more)..."
      fetch "ollama-linux-amd64-rocm" || echo "(That part didn't download; her AI will use the processor instead.)"
    fi
    mv -- "$DEST/ollama.part" "$DEST/ollama"
  fi

  echo
  echo "Downloading her mind ($BRAIN)..."
  PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
  mkdir -p "$DEST/ollama-home" "$DEST/models"
  OLLAMA_HOST="127.0.0.1:$PORT" OLLAMA_MODELS="$DEST/models" HOME="$DEST/ollama-home" \
    "$OLLAMA" serve >"$DEST/ollama-home/install.log" 2>&1 &
  SERVE=$!
  trap 'kill $SERVE 2>/dev/null || true' EXIT
  for _ in $(seq 1 80); do
    curl --silent --fail "http://127.0.0.1:$PORT/api/version" >/dev/null 2>&1 && break
    kill -0 $SERVE 2>/dev/null || break
    sleep 0.25
  done
  if OLLAMA_HOST="127.0.0.1:$PORT" HOME="$DEST/ollama-home" "$OLLAMA" pull "$BRAIN"; then
    echo "$BRAIN" > "$DEST/brain"
    # the mind she had before isn't needed any more: free its space
    if [[ -n "$OLD_BRAIN" && "$OLD_BRAIN" != "$BRAIN" ]]; then
      OLLAMA_HOST="127.0.0.1:$PORT" HOME="$DEST/ollama-home" "$OLLAMA" rm "$OLD_BRAIN" >/dev/null 2>&1 \
        && echo "Removed her old mind ($OLD_BRAIN)."
    fi
  else
    echo "Her mind didn't download. She'll use simple lines until you run ./install.sh again."
  fi
  kill $SERVE 2>/dev/null || true
  wait $SERVE 2>/dev/null || true
  trap - EXIT
fi

cat > "$BIN/ivy.new" <<EOF
#!/bin/sh
# ivy-game launcher: playing runs in the background (her window is the game),
# other commands (reset, memory, security, ai) answer here.
# Each start checks GitHub for a newer version first (IVY_NO_UPDATE=1 skips it).
GAME="$DEST/ivy.py"
SRC="$DEST/src"
LOG="\${XDG_CACHE_HOME:-\$HOME/.cache}/ivy/ivy.log"

update() {  # update [loud]
  [ -d "\$SRC/.git" ] && command -v git >/dev/null || { [ -n "\$1" ] && echo "Updates are off: run ./install.sh from a git clone of Ivy."; return 0; }
  export GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes"
  branch=\$(git -C "\$SRC" rev-parse --abbrev-ref HEAD)
  if ! timeout 20 git -C "\$SRC" fetch -q origin "\$branch" 2>/dev/null; then
    [ -n "\$1" ] && echo "Couldn't reach GitHub to check for updates."
    return 0
  fi
  if [ "\$(git -C "\$SRC" rev-parse HEAD)" = "\$(git -C "\$SRC" rev-parse FETCH_HEAD)" ]; then
    [ -n "\$1" ] && echo "Ivy is up to date."
    return 0
  fi
  echo "Updating Ivy..."
  if git -C "\$SRC" reset -q --hard FETCH_HEAD && bash "\$SRC/install.sh" --update >/dev/null 2>&1; then
    echo "Ivy was updated: \$(git -C "\$SRC" log -1 --format=%s)"
    command -v notify-send >/dev/null && notify-send -a Ivy "Ivy was updated" "\$(git -C "\$SRC" log -1 --format=%s)" 2>/dev/null
  else
    echo "The update didn't install; starting the version you have."
  fi
}

if [ "\${1:-}" = "update" ]; then update loud; exit 0; fi
detach=0
case "\${1:-}" in ""|play|--fullscreen|--model|--model=*) detach=1 ;; esac
for a in "\$@"; do case "\$a" in --here|--no-browser) detach=0 ;; esac; done
[ "\$detach" = 1 ] && [ -z "\$IVY_NO_UPDATE" ] && update
if [ "\$detach" = 1 ]; then
  mkdir -p "\$(dirname "\$LOG")"
  setsid python3 "\$GAME" "\$@" >"\$LOG" 2>&1 </dev/null &
  echo "Ivy is opening in her own window. You can close this terminal."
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
Icon=$DEST/game/icon.svg
Terminal=false
Categories=Game;
EOF

[[ $UPDATE == 1 ]] && exit 0
echo
echo "Installed. Start it with: ivy   (or 'Ivy' in your application menu)"
case ":$PATH:" in
  *":$BIN:"*)
    FOUND="$(command -v ivy 2>/dev/null || true)"
    if [[ -n "$FOUND" && "$FOUND" != "$BIN/ivy" ]]; then
      echo
      echo "WARNING: typing 'ivy' runs another Ivy at $FOUND (probably the old terminal version),"
      echo "         not this one. Remove it:  sudo rm $FOUND   (then open a new terminal)"
      echo "         Until then, start this one with: $BIN/ivy"
    fi ;;
  *)
    echo
    echo "Note: $BIN isn't on your PATH, so 'ivy' may not be found (or may run an older Ivy)."
    echo "      Start it with: $BIN/ivy   or from the application menu."
    echo "      To fix 'ivy' for good:  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc"
    echo "      (fish: fish_add_path ~/.local/bin), then open a new terminal." ;;
esac
