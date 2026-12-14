# Bot Mineflayer para Minecraft 26.3 — Asgard Legacy

Bot para `play.asgardlegacy.com` (Paper 26.3, protocolo 777) usando **Mineflayer + ViaProxy**.

```
Mineflayer (proto 1.18.2 / 758)
      |
      v
ViaProxy (127.0.0.1:25566)  <-- traduce 758 <-> 777 (26.3)
      |
      v
play.asgardlegacy.com:25565
```

---

## Características

- **AFK desactivado por defecto**. Se activa/apaga con comando.
- **Auto-relog SIEMPRE activo**: si se cae, reconecta solo.
- Comandos sin adjuntarse a la sesión (`./cmd.sh "afk on"`).
- Soporta cuenta **premium** (`VIA_AUTH=ACCOUNT`) o **no premium** (`VIA_AUTH=NONE`).

---

## 1. Instalar dependencias en Termux

Termux desde **F-Droid**:

```bash
pkg update && pkg upgrade -y
pkg install -y nodejs-lts openjdk-21 tmux curl nano
```

Verificar:

```bash
node -v        # >= 18
java -version  # >= 21
tmux -V
```

---

## 2. Copiar el proyecto e instalar

```bash
cd ~/mineflayer-26.3-bot
npm install
chmod +x start.sh stop.sh cmd.sh setup-account.sh
```

---

## 3. Configurar `.env`

```bash
cp .env.example .env
nano .env
```

| Variable | Valor para Asgard | Notas |
|----------|-------------------|-------|
| `SERVER_HOST` | `play.asgardlegacy.com` | Ya viene puesto |
| `SERVER_PORT` | `25565` | |
| `TARGET_VERSION` | `26.3` | Confirmado (proto 777) |
| `VIA_AUTH` | `ACCOUNT` o `NONE` | Premium o no premium |
| `MC_INGAME_NAME` | `TuNombre` | Nombre in-game exacto |
| `AFK_ENABLED` | `false` | Arranca apagado |

---

## 4. Cuenta Microsoft (solo si `VIA_AUTH=ACCOUNT`)

La autenticación con Microsoft la hace **ViaProxy**, no el bot.

```bash
chmod +x setup-account.sh
./setup-account.sh
```

El script descarga ViaProxy y abre el modo CLI. Dentro escribí:

```
account add microsoft
# -> abre el link que muestra, ingresa el codigo, loguea tu cuenta

account list
# -> verifica que aparece (index 0)

exit
```

Después en `.env`:

```
VIA_AUTH=ACCOUNT
MC_INGAME_NAME=TuNombreExactoEnMinecraft
```

> Si el server te deja entrar sin premium, usá `VIA_AUTH=NONE`
> y cualquier `MC_INGAME_NAME`.

---

## 5. Iniciar / detener / comandos

```bash
./start.sh          # arranca ViaProxy + bot (en tmux)
./stop.sh           # detiene todo
```

### Cambiar de servidor rápido

```bash
./use-asgard.sh      # play.asgardlegacy.com (26.3)
./use-servicraft.sh  # servicraft.org (1.18.2)
```

Cada uno actualiza `.env` y reinicia el bot automáticamente.

### Chat interactivo (escribir y Enter)

```bash
./chat.sh
```

```
Chat> /towny pacifico
[enviado] /towny pacifico
Chat> hola a todos
[enviado] hola a todos
Chat> salir
```

Cualquier línea se manda al servidor:
- `/comando` → se ejecuta como comando.
- `texto` → se manda como mensaje de chat.
- `afk on` / `afk off` / `status` / `help` → comandos del bot.

### Comandos directos (sin prompt)

```bash
./cmd.sh "afk on"
./cmd.sh "afk off"
./cmd.sh "afk status"
./cmd.sh "quit"
```

### Ver el bot en vivo

```bash
tmux attach -t mcbot
# salir sin cerrar: Ctrl+B, luego D
```

### Logs

```bash
tail -f logs/bot.log logs/viaproxy.log
```

---

## 6. Auto-arranque al encender el teléfono (opcional)

Instala **Termux:Boot** desde F-Droid y:

```bash
mkdir -p ~/.termux/boot
cat > ~/.termux/boot/mcbot.sh << 'EOF'
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock
cd ~/mineflayer-26.3-bot
./start.sh
EOF
chmod +x ~/.termux/boot/mcbot.sh
```

---

## 7. Ajustar anti-AFK

En `.env`:

| Variable | Default | Que hace |
|----------|---------|----------|
| `AFK_MIN_SECONDS` | 25 | Minimo entre acciones |
| `AFK_MAX_SECONDS` | 60 | Maximo entre acciones |
| `RECONNECT_DELAY` | 30 | Segundos antes de reconectar (**siempre activo**) |

Acciones aleatorias: caminar, mirar, saltar, inventario, hotbar.

---

## Problemas comunes

| Síntoma | Causa / Fix |
|---------|-------------|
| `java: command not found` | `pkg install openjdk-21` |
| `tmux: command not found` | `pkg install tmux` |
| `Connection refused` a 25566 | ViaProxy no arrancó. Mira `logs/viaproxy.log`. |
| `Unknown protocol version 26.3` | ViaProxy viejo. Borra `ViaProxy.jar` y reejecuta `start.sh`. |
| Kick `Invalid session` | Cuenta Microsoft mal configurada / sin Minecraft Java. Revisa `account list`. |
| Kick `Protocol mismatch` | `TARGET_VERSION` incorrecto. |
| Android mata el bot | Batería "sin restricciones" para Termux + `termux-wake-lock`. |
| El bot no reconecta | No debería pasar: auto-relog es fijo. Revisa `logs/bot.log`. |
