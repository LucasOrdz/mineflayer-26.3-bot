#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  use-asgard.sh - Cambia al servidor Asgard Legacy y reinicia
#  Uso: ./use-asgard.sh
# ============================================================
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  cp .env.example .env
fi

sed -i 's/^SERVER_HOST=.*/SERVER_HOST=play.asgardlegacy.com/' .env
sed -i 's/^TARGET_VERSION=.*/TARGET_VERSION=26.3/' .env

echo "Servidor configurado: play.asgardlegacy.com (26.3)"
echo "Reiniciando bot..."
./stop.sh
sleep 1
./start.sh
