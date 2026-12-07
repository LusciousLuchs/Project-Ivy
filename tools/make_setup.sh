#!/usr/bin/env bash
# Builds Ivy-Setup.sh: one file holding the whole game and its installer.
#   tools/make_setup.sh [out-dir]     (the committed version, HEAD)
# Run it with `bash Ivy-Setup.sh` (or double-click: it opens a terminal).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/dist}"
mkdir -p "$OUT"
VER="$(git -C "$ROOT" rev-parse HEAD)"
F="$OUT/Ivy-Setup.sh"

cat > "$F" <<EOF
#!/usr/bin/env bash
# Ivy's installer. Run it with:  bash Ivy-Setup.sh
# (--small, --big, --no-ai, --yes and --remove work as in install.sh)
set -e
if [[ -z "\${IVY_IN_TERM:-}" && ! -t 0 && ! -t 1 && -n "\${DISPLAY:-}\${WAYLAND_DISPLAY:-}" ]]; then
  # started without a terminal (double-clicked): open one to show what it's doing
  self="\$(readlink -f "\$0")"
  export IVY_IN_TERM=1
  for t in konsole gnome-terminal kgx xfce4-terminal kitty alacritty xterm; do
    command -v \$t >/dev/null || continue
    case \$t in
      gnome-terminal|kgx) exec \$t -- bash "\$self" "\$@" ;;
      xfce4-terminal) exec \$t -x bash "\$self" "\$@" ;;
      kitty) exec \$t bash "\$self" "\$@" ;;
      *) exec \$t -e bash "\$self" "\$@" ;;
    esac
  done
fi
tmp="\$(mktemp -d)"; trap 'rm -rf "\$tmp"' EXIT
start=\$(awk '/^__IVY_GAME__\$/ { print NR + 1; exit }' "\$0")
tail -n +"\$start" "\$0" | tar -xz -C "\$tmp"
rc=0
IVY_VERSION=$VER bash "\$tmp/install.sh" "\$@" || rc=\$?
if [[ -n "\${IVY_IN_TERM:-}" ]]; then read -r -p "Press Enter to close this window." _ </dev/tty || true; fi
exit \$rc
__IVY_GAME__
EOF
git -C "$ROOT" archive --format=tar HEAD install.sh ivy.py game | gzip -9 >> "$F"
chmod 0755 "$F"
echo "$F ($(du -h "$F" | cut -f1), version ${VER:0:7})"
