import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import pino from "pino";
import QRCode from "qrcode";
import makeWASocket, {
  Browsers,
  DisconnectReason,
  fetchLatestBaileysVersion,
  useMultiFileAuthState
} from "@whiskeysockets/baileys";

const PORT = Number(process.env.PORT || 3100);
const AUTH_DIR = process.env.AUTH_DIR || "/app/auth_info";
const logger = pino({ level: "warn" });

let sock = null;
let isConnected = false;
let senderNumber = null;
let latestQr = null;
let latestQrDataUrl = null;
let lastPairingCode = null;
let connectionState = "initializing";
let qrWaiters = [];

function resolveQrWaiters() {
  const list = qrWaiters;
  qrWaiters = [];
  for (const fn of list) {
    try { fn(); } catch (_) {}
  }
}

function waitForSocketQrOrReady(timeoutMs = 7000) {
  if (latestQr || isConnected) return Promise.resolve();
  return new Promise((resolve) => {
    const timer = setTimeout(resolve, timeoutMs);
    qrWaiters.push(() => {
      clearTimeout(timer);
      resolve();
    });
  });
}

function clearAuthFolder() {
  try {
    if (fs.existsSync(AUTH_DIR)) {
      for (const entry of fs.readdirSync(AUTH_DIR)) {
        fs.rmSync(path.join(AUTH_DIR, entry), { recursive: true, force: true });
      }
    }
  } catch (e) {
    console.error("Failed clearing auth dir:", e);
  }
}

async function startWhatsAppSocket() {
  fs.mkdirSync(AUTH_DIR, { recursive: true });
  const { state, saveCreds } = await useMultiFileAuthState(AUTH_DIR);
  let version = [2, 3000, 1017531287];
  try {
    const latest = await fetchLatestBaileysVersion();
    if (latest?.version) version = latest.version;
  } catch (_) {}

  sock = makeWASocket({
    version,
    logger,
    auth: state,
    printQRInTerminal: false,
    browser: Browsers.ubuntu("Chrome"),
    markOnlineOnConnect: false,
    syncFullHistory: false
  });

  sock.ev.on("creds.update", saveCreds);

  sock.ev.on("connection.update", async (update) => {
    const { connection, lastDisconnect, qr } = update;
    if (qr) {
      latestQr = qr;
      connectionState = "awaiting_pairing";
      try {
        latestQrDataUrl = await QRCode.toDataURL(qr, { margin: 1, width: 280 });
      } catch (_) {}
      resolveQrWaiters();
    }

    if (connection === "open") {
      isConnected = true;
      connectionState = "connected";
      latestQr = null;
      latestQrDataUrl = null;
      const rawId = sock.user?.id || "";
      senderNumber = rawId.split(":")[0].split("@")[0] || null;
      console.log("DriveGuard WhatsApp Sender Connected:", senderNumber);
      resolveQrWaiters();
    } else if (connection === "close") {
      isConnected = false;
      const statusCode = lastDisconnect?.error?.output?.statusCode;
      const loggedOut = statusCode === DisconnectReason.loggedOut;
      connectionState = loggedOut ? "logged_out" : "reconnecting";
      console.warn("WhatsApp socket closed. code=", statusCode, "loggedOut=", loggedOut);
      if (loggedOut) {
        senderNumber = null;
        lastPairingCode = null;
        clearAuthFolder();
      }
      setTimeout(() => {
        startWhatsAppSocket().catch((err) => console.error("Restart WA error:", err));
      }, 2200);
    }
  });
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let body = "";
    req.on("data", (chunk) => {
      body += chunk;
      if (body.length > 100_000) reject(new Error("Body too large"));
    });
    req.on("end", () => {
      if (!body.trim()) return resolve({});
      try {
        resolve(JSON.parse(body));
      } catch (e) {
        reject(e);
      }
    });
    req.on("error", reject);
  });
}

function sendJson(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(data));
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url || "/", `http://127.0.0.1:${PORT}`);

    if (req.method === "GET" && url.pathname === "/status") {
      return sendJson(res, 200, {
        connected: isConnected,
        state: connectionState,
        sender_number: senderNumber,
        last_pairing_code: lastPairingCode,
        has_qr: !!latestQrDataUrl,
        qr_data_url: latestQrDataUrl
      });
    }

    if (req.method === "POST" && url.pathname === "/reset") {
      try { sock?.end(undefined); } catch (_) {}
      isConnected = false;
      senderNumber = null;
      latestQr = null;
      latestQrDataUrl = null;
      lastPairingCode = null;
      clearAuthFolder();
      await startWhatsAppSocket();
      return sendJson(res, 200, { ok: true, message: "WhatsApp auth state reset" });
    }

    if (req.method === "POST" && url.pathname === "/pair") {
      const body = await readJsonBody(req);
      const digits = String(body.phone || "").replace(/\D/g, "");
      if (digits.length < 10) {
        return sendJson(res, 400, { ok: false, error: "Enter full phone number with country code (e.g. 919876543210)" });
      }
      if (isConnected) {
        return sendJson(res, 200, {
          ok: true,
          already_connected: true,
          sender_number: senderNumber
        });
      }
      if (!sock) {
        await startWhatsAppSocket();
      }
      await waitForSocketQrOrReady(6500);
      const rawCode = await sock.requestPairingCode(digits);
      const formatted =
        rawCode && rawCode.length === 8
          ? `${rawCode.slice(0, 4)}-${rawCode.slice(4)}`
          : rawCode;
      lastPairingCode = formatted;
      return sendJson(res, 200, {
        ok: true,
        phone: digits,
        pairing_code: formatted
      });
    }

    if (req.method === "POST" && url.pathname === "/send-otp") {
      const body = await readJsonBody(req);
      const digits = String(body.to_phone || "").replace(/\D/g, "");
      const otpCode = String(body.otp_code || "").trim();
      if (digits.length < 8 || !otpCode) {
        return sendJson(res, 400, { ok: false, error: "to_phone and otp_code are required" });
      }
      if (!isConnected || !sock) {
        return sendJson(res, 503, {
          ok: false,
          sender_linked: false,
          error: "WhatsApp sender number is not linked yet"
        });
      }

      let targetJid = `${digits}@s.whatsapp.net`;
      try {
        const lookup = await sock.onWhatsApp(targetJid);
        if (Array.isArray(lookup) && lookup.length > 0) {
          if (lookup[0].exists === false) {
            return sendJson(res, 400, {
              ok: false,
              error: `The number +${digits} is not registered on WhatsApp`
            });
          }
          if (lookup[0].jid) targetJid = lookup[0].jid;
        }
      } catch (_) {}

      const text =
        `🛡️ *DriveGuard Login OTP*\n\n` +
        `Your one-time verification code is: *${otpCode}*\n\n` +
        `Valid for 5 minutes. Do not share this code with anyone.`;

      await sock.sendMessage(targetJid, { text });
      return sendJson(res, 200, {
        ok: true,
        delivered: true,
        sender_number: senderNumber,
        to_jid: targetJid
      });
    }

    return sendJson(res, 404, { error: "Not found" });
  } catch (err) {
    console.error("WhatsApp gateway error:", err);
    return sendJson(res, 500, { ok: false, error: String(err?.message || err) });
  }
});

startWhatsAppSocket().catch((err) => console.error("Initial WA start error:", err));

server.listen(PORT, "0.0.0.0", () => {
  console.log(`DriveGuard WhatsApp OTP Gateway listening on 0.0.0.0:${PORT}`);
});
