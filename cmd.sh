#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  cmd.sh - Envia un comando al bot sin adjuntarse a tmux
#  Uso:
#    ./cmd.sh "afk on"
#    ./cmd.sh "afk off"
#    ./cmd.sh "afk status"
#    ./cmd.sh "quit"
# ============================================================
cd "$(dirname "$0")"

TMUX_SESSION="mcbot"

if [ $# -eq 0 ]; then
  echo "Uso: ./cmd.sh \"afk on\" | \"afk off\" | \"afk status\" | \"quit\""
  exit 1
fi

if ! command -v tmux >/dev/null 2>&1; then
  echo "ERROR: tmux no instalado. pkg install tmux"
  exit 1
fi

if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
  echo "ERROR: el bot no esta corriendo (no existe sesion tmux '$TMUX_SESSION')."
  echo "Inicialo con: ./start.sh"
  exit 1
fi

CMD="$*"
tmux send-keys -t "$TMUX_SESSION" "$CMD" Enter
echo "[enviado] $CMD"
