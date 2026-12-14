/**
 * bot.js - Bot Mineflayer para Minecraft 26.3 via ViaProxy
 * ---------------------------------------------------------
 * Servidor: play.asgardlegacy.com (Paper 26.3, proto 777)
 *
 * Flujo:
 *   Mineflayer (auth offline) -> 127.0.0.1:PROXY_PORT -> ViaProxy -> SERVER 26.3
 *
 * Comandos (escribir en la terminal donde corre el bot):
 *   afk on       -> activa el anti-AFK
 *   afk off      -> desactiva el anti-AFK
 *   afk status   -> muestra estado
 *   status       -> muestra info del bot/servidor
 *   quit         -> desconecta y cierra
 *
 * Auto-relog: SIEMPRE activo (fijo).
 */
'use strict';

require('dotenv').config();
const mineflayer = require('mineflayer');
const { pathfinder, Movements, goals } = require('mineflayer-pathfinder');
const readline = require('readline');

// ---------- Config ----------
const CFG = {
  host: process.env.SERVER_HOST || 'localhost',
  port: parseInt(process.env.SERVER_PORT || '25565', 10),
  username: process.env.MC_INGAME_NAME || 'BotAFK',
  proxyPort: parseInt(process.env.PROXY_PORT || '25566', 10),
  listenVersion: process.env.PROXY_LISTEN_VERSION || '1.18.2',
  afkMin: parseInt(process.env.AFK_MIN_SECONDS || '25', 10) * 1000,
  afkMax: parseInt(process.env.AFK_MAX_SECONDS || '60', 10) * 1000,
  afkEnabledByDefault: (process.env.AFK_ENABLED || 'false').toLowerCase() === 'true',
  reconnectDelay: parseInt(process.env.RECONNECT_DELAY || '30', 10) * 1000,
};

// ---------- Estado ----------
let bot = null;
let afkTimer = null;
let reconnectTimer = null;
let shuttingDown = false;
let afkEnabled = false;          // SIEMPRE arranca desactivado
let afkActions = 0;
let connectCount = 0;

// ---------- Log ----------
function log(...args) {
  const ts = new Date().toISOString().replace('T', ' ').slice(0, 19);
  console.log(`[${ts}]`, ...args);
}

// ---------- Bot ----------
function createBot() {
  connectCount++;
  log(`Conexion #${connectCount} -> ViaProxy 127.0.0.1:${CFG.proxyPort} como "${CFG.username}" (proto ${CFG.listenVersion})`);
  log(`Servidor destino: ${CFG.host}:${CFG.port}`);

  bot = mineflayer.createBot({
    host: '127.0.0.1',
    port: CFG.proxyPort,
    username: CFG.username,
    auth: 'offline',       // ViaProxy maneja la auth con el server real
    version: CFG.listenVersion,
    hideErrors: false,
  });

  bot.loadPlugin(pathfinder);

  bot.once('spawn', onSpawn);
  bot.on('chat', (username, message) => {
    if (username === bot.username) return;
    // Formato tipo chat, con color
    console.log(`\x1b[36m<${username}>\x1b[0m ${message}`);
  });
  bot.on('playerJoined', (player) => {
    if (player.username !== bot.username) {
      console.log(`\x1b[33m[+] ${player.username} entro al servidor\x1b[0m`);
    }
  });
  bot.on('playerLeft', (player) => {
    if (player.username !== bot.username) {
      console.log(`\x1b[33m[-] ${player.username} salio del servidor\x1b[0m`);
    }
  });
  bot.on('kicked', (reason) => {
    log('KICKED:', typeof reason === 'string' ? reason : JSON.stringify(reason));
  });
  bot.on('error', (err) => {
    log('ERROR:', err.message || err);
  });
  bot.on('end', onEnd);
  bot.on('death', () => log('El bot murio, esperando respawn...'));
}

function onSpawn() {
  log('Spawneado en el servidor.');

  const mcData = require('minecraft-data')(bot.version);
  const movements = new Movements(bot, mcData);
  movements.allowSprint = true;
  movements.canDig = false;
  bot.pathfinder.setMovements(movements);

  // AFK arranca desactivado por defecto (salvo AFK_ENABLED=true)
  afkEnabled = CFG.afkEnabledByDefault;
  if (afkEnabled) {
    startAfk();
  } else {
    log('Anti-AFK DESACTIVADO. Escribi "afk on" para activarlo.');
  }
}

// ---------- Anti-AFK ----------
function startAfk() {
  if (afkTimer) clearTimeout(afkTimer);
  afkEnabled = true;
  afkActions = 0;
  log('Anti-AFK ACTIVADO.');
  scheduleNextAction();
}

function stopAfk() {
  afkEnabled = false;
  clearTimeout(afkTimer);
  afkTimer = null;
  log(`Anti-AFK DESACTIVADO. (acciones realizadas: ${afkActions})`);
}

function scheduleNextAction() {
  if (shuttingDown || !afkEnabled) return;
  clearTimeout(afkTimer);

  const delay = CFG.afkMin + Math.random() * (CFG.afkMax - CFG.afkMin);
  afkTimer = setTimeout(() => {
    if (!afkEnabled) return;
    doRandomAction();
    scheduleNextAction();
  }, delay);
}

function doRandomAction() {
  if (!bot || !bot.entity) return;
  if (bot.pathfinder.isMoving()) return;

  afkActions++;
  const r = Math.random();

  if (r < 0.40) {
    const pos = bot.entity.position.offset(
      (Math.random() - 0.5) * 4,
      0,
      (Math.random() - 0.5) * 4
    ).floored();
    const block = bot.blockAt(pos);
    if (block && block.name !== 'air') pos.y += 1;
    bot.pathfinder.setGoal(new goals.GoalBlock(pos.x, pos.y, pos.z), false);
    log(`[AFK #${afkActions}] caminar`);
  } else if (r < 0.70) {
    bot.look(
      bot.entity.yaw + (Math.random() - 0.5) * 0.8,
      bot.entity.pitch + (Math.random() - 0.5) * 0.3,
      true
    );
    log(`[AFK #${afkActions}] mirar`);
  } else if (r < 0.85) {
    bot.setControlState('jump', true);
    setTimeout(() => {
      if (bot) bot.setControlState('jump', false);
    }, 80 + Math.random() * 120);
    log(`[AFK #${afkActions}] saltar`);
  } else {
    if (Math.random() < 0.5) {
      bot.openInventory(bot.inventory);
      setTimeout(() => {
        if (bot) bot.closeInventory().catch(() => {});
      }, 150);
      log(`[AFK #${afkActions}] inventario`);
    } else {
      bot.setQuickBarSlot(Math.floor(Math.random() * 9));
      log(`[AFK #${afkActions}] hotbar`);
    }
  }
}

// ---------- Auto-relog (SIEMPRE activo) ----------
function onEnd(reason) {
  clearTimeout(afkTimer);
  afkTimer = null;
  log('Desconectado:', reason || 'sin razon');

  if (shuttingDown) {
    process.exit(0);
  }

  log(`Auto-relog en ${CFG.reconnectDelay / 1000}s... (siempre activo)`);
  clearTimeout(reconnectTimer);
  reconnectTimer = setTimeout(() => {
    if (shuttingDown) return;
    createBot();
  }, CFG.reconnectDelay);
}

// ---------- Comandos por consola ----------
function handleCommand(line) {
  const raw = line.trim();
  if (!raw) return;
  const lower = raw.toLowerCase();

  // --- Comandos con argumento: say / chat / cmd / send ---
  const m = raw.match(/^(say|chat|cmd|send)\s+([\s\S]+)$/i);
  if (m) {
    const sub = m[1].toLowerCase();
    let text = m[2].trim();

    if (sub === 'cmd' || sub === 'send') {
      if (!text.startsWith('/')) text = '/' + text;
    }

    if (!bot || !bot.entity) {
      log('No se puede enviar: el bot no esta conectado.');
      return;
    }

    bot.chat(text);
    log(`[enviado] ${text}`);
    return;
  }

  switch (lower) {
    case 'afk on':
    case 'afk':
      if (afkEnabled) {
        log('El anti-AFK ya estaba activado.');
      } else if (!bot || !bot.entity) {
        log('No se puede activar: el bot no esta conectado.');
      } else {
        startAfk();
      }
      break;

    case 'afk off':
      if (!afkEnabled) {
        log('El anti-AFK ya estaba desactivado.');
      } else {
        stopAfk();
      }
      break;

    case 'afk status':
    case 'status':
      log('------ ESTADO ------');
      log(`  Conectado : ${bot && bot.entity ? 'SI' : 'NO'}`);
      log(`  AFK       : ${afkEnabled ? 'ACTIVADO' : 'DESACTIVADO'}`);
      log(`  Acciones  : ${afkActions}`);
      log(`  Conexiones: ${connectCount}`);
      if (bot && bot.entity) {
        const p = bot.entity.position;
        log(`  Posicion  : ${p.x.toFixed(1)}, ${p.y.toFixed(1)}, ${p.z.toFixed(1)}`);
      }
      log('--------------------');
      break;

    case 'help':
    case 'ayuda':
      log('------ COMANDOS ------');
      log('  afk on            -> activar anti-AFK');
      log('  afk off           -> desactivar anti-AFK');
      log('  afk status        -> ver estado');
      log('  say <texto>       -> hablar en el chat');
      log('  cmd <comando>     -> ejecutar comando (ej: cmd spawn)');
      log('  quit              -> cerrar');
      log('');
      log('  Cualquier otro texto se manda al chat.');
      log('  Si empieza con "/" se manda como comando.');
      log('  Ej: hola        -> chat "hola"');
      log('  Ej: /spawn      -> comando /spawn');
      log('----------------------');
      break;

    case 'quit':
    case 'exit':
    case 'stop':
      shutdown('comando quit');
      break;

    case 'clear':
    case 'cls':
      console.clear();
      break;

    default:
      // Cualquier otra cosa: mandarla al chat del servidor
      if (!bot || !bot.entity) {
        log(`Comando desconocido: "${raw}" (no conectado). Escribi "help".`);
        return;
      }
      bot.chat(raw);
      log(`[chat] ${raw}`);
  }
}

function shutdown(signal) {
  if (shuttingDown) return;
  shuttingDown = true;
  log(`Cerrando (${signal})...`);
  clearTimeout(afkTimer);
  clearTimeout(reconnectTimer);
  try { if (bot) bot.quit(); } catch (_) { /* ignore */ }
  setTimeout(() => process.exit(0), 1000);
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));

// ---------- Arranque ----------
const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
rl.on('line', handleCommand);

log('Bot iniciado. Escribi "help" para ver los comandos.');
log(`AFK por defecto: ${CFG.afkEnabledByDefault ? 'ACTIVADO' : 'DESACTIVADO'}`);
log('Auto-relog: SIEMPRE ACTIVO');

createBot();
