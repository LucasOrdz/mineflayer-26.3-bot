#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  stop.sh - Detiene Bot (tmux) y ViaProxy
#  Uso:  ./stop.sh
# ============================================================
cd "$(dirname "$0")"

TMUX_SESSION="mcbot"

# Bot (tmux)
if command -v tmux >/dev/null 2>&1 && tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
  echo "Deteniendo bot (tmux $TMUX_SESSION)..."
  # Enviar quit limpio
  tmux send-keys -t "$TMUX_SESSION" "quit" Enter
  sleep 2
  if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
    tmux kill-session -t "$TMUX_SESSION"
  fi
  echo "Bot detenido."
else
  echo "Bot: no estaba corriendo."
fi
rm -f run/bot.session

# ViaProxy
if [ -f run/viaproxy.pid ]; then
  pid="$(cat run/viaproxy.pid)"
  if kill -0 "$pid" 2>/dev/null; then
    echo "Deteniendo ViaProxy (PID $pid)..."
    kill "$pid" 2>/dev/null || true
    sleep 1
    kill -9 "$pid" 2>/dev/null || true
  else
    echo "ViaProxy: no estaba corriendo."
  fi
  rm -f run/viaproxy.pid
else
  echo "ViaProxy: no hay PID."
fi

# Wake lock
if command -v termux-wake-unlock >/dev/null 2>&1; then
  termux-wake-unlock
  echo "Wake lock liberado."
fi

echo "Todo detenido."
