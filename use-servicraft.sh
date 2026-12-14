#!/data/data/com.termux/files/usr/bin/bash
# ============================================================
#  use-servicraft.sh - Cambia al servidor Servicraft y reinicia
#  Uso: ./use-servicraft.sh
# ============================================================
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  cp .env.example .env
fi

sed -i 's/^SERVER_HOST=.*/SERVER_HOST=servicraft.org/' .env
sed -i 's/^TARGET_VERSION=.*/TARGET_VERSION=1.18.2/' .env

echo "Servidor configurado: servicraft.org (1.18.2)"
echo "Reiniciando bot..."
./stop.sh
sleep 1
./start.sh
