#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  setup-account.sh - Agrega tu cuenta Microsoft a ViaProxy
#  Uso:  ./setup-account.sh
#  (solo si VIA_AUTH=ACCOUNT en .env)
# ============================================================
set -e

cd "$(dirname "$0")"

VIAPROXY_JAR="ViaProxy.jar"
VIAPROXY_URL="https://github.com/ViaVersion/ViaProxy/releases/download/v3.4.13/ViaProxy-3.4.13.jar"

if ! command -v java >/dev/null 2>&1; then
  echo "ERROR: Java no instalado. Ejecuta: pkg install openjdk-21"
  exit 1
fi

if [ ! -f "$VIAPROXY_JAR" ]; then
  echo "Descargando ViaProxy 3.4.13..."
  curl -fL -o "$VIAPROXY_JAR" "$VIAPROXY_URL"
fi

echo ""
echo "============================================"
echo " Se va a abrir ViaProxy en modo CLI."
echo ""
echo " Escribi estos comandos:"
echo "   1)  account add microsoft"
echo "       (abre un link -> loguea tu cuenta Microsoft)"
echo "   2)  account list"
echo "       (verifica que la cuenta aparece)"
echo "   3)  exit"
echo "============================================"
echo ""
sleep 2

java -jar "$VIAPROXY_JAR" cli
