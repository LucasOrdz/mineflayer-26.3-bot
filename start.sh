#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  start.sh - Inicia ViaProxy + Bot en Termux
#  Uso:  ./start.sh
# ============================================================
set -e

cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "ERROR: no existe .env. Copia y edita:"
  echo "  cp .env.example .env && nano .env"
  exit 1
fi

# Cargar .env
set -a
. ./.env
set +a

SERVER_HOST="${SERVER_HOST:-localhost}"
SERVER_PORT="${SERVER_PORT:-25565}"
PROXY_PORT="${PROXY_PORT:-25566}"
TARGET_VERSION="${TARGET_VERSION:-26.3}"
VIA_AUTH="${VIA_AUTH:-NONE}"
TMUX_SESSION="mcbot"

VIAPROXY_JAR="ViaProxy.jar"
VIAPROXY_URL="https://github.com/ViaVersion/ViaProxy/releases/download/v3.4.13/ViaProxy-3.4.13.jar"

# ---- 1. Dependencias ----
if ! command -v java >/dev/null 2>&1; then
  echo "ERROR: Java no instalado. Ejecuta: pkg install openjdk-21"
  exit 1
fi
if ! command -v tmux >/dev/null 2>&1; then
  echo "ERROR: tmux no instalado. Ejecuta: pkg install tmux"
  exit 1
fi

# ---- 2. Descargar ViaProxy ----
if [ ! -f "$VIAPROXY_JAR" ]; then
  echo "Descargando ViaProxy 3.4.13..."
  if ! curl -fL -o "$VIAPROXY_JAR" "$VIAPROXY_URL"; then
    echo "Fallo el download. Descarga manual desde:"
    echo "  https://github.com/ViaVersion/ViaProxy/releases"
    echo "y guarda el .jar como ViaProxy.jar"
    exit 1
  fi
fi

# ---- 3. Generar viaproxy.yml ----
cat > viaproxy.yml <<EOF
frontend:
  bind-address: 127.0.0.1:${PROXY_PORT}
  online-mode: false
  compression-threshold: 256
  suppress-packet-errors: false
  haproxy: false
  log-client-status-requests: false
  motd:
    description: ''
    favicon-path: ''
  resource-pack-url: ''
  wildcard-domain-handling: NONE
proxy:
  minecraft-account-index: 0
  bungeecord-player-info-passthrough: false
  allow-legacy-client-passthrough: false
  chat-signing: true
  rewrite-handshake-packet: true
  rewrite-transfer-packets: true
  fake-accept-resource-packs: false
  simple-voice-chat-support: false
  fix-fabric-particle-api: true
  skip-config-state-packet-queue: false
  log-ips: true
backend:
  address: ${SERVER_HOST}:${SERVER_PORT}
  version: ${TARGET_VERSION}
  connect-timeout: 8000
  auth-method: ${VIA_AUTH}
  betacraft-auth: false
  allow-beta-pinging: false
  haproxy: false
advanced:
  ignore-protocol-translation-errors: false
EOF

echo "viaproxy.yml generado (auth=$VIA_AUTH, target=$SERVER_HOST:$SERVER_PORT v$TARGET_VERSION)"

mkdir -p logs run

# ---- 4. Iniciar ViaProxy ----
if [ -f run/viaproxy.pid ] && kill -0 "$(cat run/viaproxy.pid)" 2>/dev/null; then
  echo "ViaProxy ya corriendo (PID $(cat run/viaproxy.pid))."
else
  echo "Iniciando ViaProxy..."
  nohup java -jar "$VIAPROXY_JAR" config viaproxy.yml > logs/viaproxy.log 2>&1 &
  echo $! > run/viaproxy.pid
  sleep 5
  if ! kill -0 "$(cat run/viaproxy.pid)" 2>/dev/null; then
    echo "ERROR: ViaProxy murio. Ultimas lineas:"
    tail -n 30 logs/viaproxy.log
    rm -f run/viaproxy.pid
    exit 1
  fi
fi

# ---- 5. Iniciar Bot en tmux (para poder enviar comandos) ----
if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
  echo "Bot ya corriendo en tmux '$TMUX_SESSION'."
else
  echo "Iniciando bot en tmux '$TMUX_SESSION'..."
  tmux new-session -d -s "$TMUX_SESSION" -c "$(pwd)" "node bot.js 2>&1 | tee -a logs/bot.log"
  echo "$TMUX_SESSION" > run/bot.session
  sleep 3
fi

# ---- 6. Wake lock ----
if command -v termux-wake-lock >/dev/null 2>&1; then
  termux-wake-lock
  echo "Wake lock activado."
fi

echo ""
echo "============================================"
echo " Bot iniciado"
echo ""
echo " Comandos:"
echo "   ./cmd.sh \"afk on\"      -> activar anti-AFK"
echo "   ./cmd.sh \"afk off\"     -> desactivar anti-AFK"
echo "   ./cmd.sh \"afk status\"  -> ver estado"
echo ""
echo " Ver en vivo:"
echo "   tmux attach -t $TMUX_SESSION   (salir: Ctrl+B luego D)"
echo ""
echo " Detener: ./stop.sh"
echo "============================================"
