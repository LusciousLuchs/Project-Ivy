#!/usr/bin/env bash
# Installs Ivy for this user only: ~/.local/share/ivy-game, the `ivy` command
# in ~/.local/bin and an entry in the application menu.
#   ./install.sh            install or update
#   ./install.sh --remove   remove the program (her save stays: `ivy reset` erases it)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/ivy-game"
BIN="$HOME/.local/bin"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

if [[ "${1:-}" == "--remove" ]]; then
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
rm -rf -- "$DEST/game"
cp -r "$SRC/game" "$DEST/game"
install -m 0755 "$SRC/ivy.py" "$DEST/ivy.py"

cat > "$BIN/ivy" <<EOF
#!/bin/sh
# ivy-game launcher
exec python3 "$DEST/ivy.py" "\$@"
EOF
chmod 0755 "$BIN/ivy"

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

echo "Installed. Start it with: ivy   (or 'Ivy' in your application menu)"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: $BIN isn't on your PATH; add it in your shell's rc file.";; esac
