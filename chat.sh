#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  chat.sh - Prompt interactivo para hablar/comandar en el server
#  Uso:  ./chat.sh
#
#  Escribis una linea y Enter -> se manda al bot -> al servidor.
#  Ej:
#    /towny pacifico
#    hola a todos
#    afk on
#  Para salir: salir   (o Ctrl+C)
# ============================================================
cd "$(dirname "$0")"

TMUX_SESSION="mcbot"

if ! command -v tmux >/dev/null 2>&1; then
  echo "ERROR: tmux no instalado. pkg install tmux"
  exit 1
fi

if ! tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
  echo "ERROR: el bot no esta corriendo."
  echo "Inicialo primero con: ./start.sh"
  exit 1
fi

echo "============================================"
echo " Chat interactivo con el servidor"
echo " Escribi un mensaje o comando y Enter."
echo "   /towny pacifico   -> comando"
echo "   hola              -> mensaje de chat"
echo "   salir             -> terminar"
echo "============================================"
echo ""

while true; do
  printf "Chat> "
  # read -r evita interpretar backslashes
  if ! IFS= read -r line; then
    echo ""
    break
  fi

  # trim basico
  line_trim="$(printf '%s' "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"

  case "$line_trim" in
    "")
      continue
      ;;
    salir|Salir|SALIR|exit|quit)
      echo "Saliendo del chat."
      break
      ;;
  esac

  # Enviar al bot via tmux
  tmux send-keys -t "$TMUX_SESSION" "$line_trim" Enter
  echo "[enviado] $line_trim"
done
