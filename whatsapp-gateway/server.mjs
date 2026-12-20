import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import dns from "node:dns/promises";
import nodemailer from "nodemailer";
import pino from "pino";
import QRCode from "qrcode";
import * as BaileysPkg from "@whiskeysockets/baileys";

const makeWASocket = BaileysPkg.makeWASocket || BaileysPkg.default;
const {
  Browsers,
  DisconnectReason,
  fetchLatestBaileysVersion,
  useMultiFileAuthState
} = BaileysPkg;

const PORT = Number(process.env.PORT || 3100);
const AUTH_DIR = process.env.AUTH_DIR || "/app/auth_info";
const DEFAULT_WA_SENDER = String(process.env.WHATSAPP_SENDER_NUMBER || "").replace(/\D/g, "");
const logger = pino({ level: "warn" });

let sock = null;
let socketGeneration = 0;
let reconnectTimer = null;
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

function destroyActiveSocket() {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
    reconnectTimer = null;
  }
  if (sock) {
    const old = sock;
    sock = null;
    try {
      old.ev.removeAllListeners("connection.update");
      old.ev.removeAllListeners("creds.update");
    } catch (_) {}
    try {
      old.end(undefined);
    } catch (_) {}
  }
}

async function startWhatsAppSocket() {
  destroyActiveSocket();
  const myGen = ++socketGeneration;

  fs.mkdirSync(AUTH_DIR, { recursive: true });
  const { state, saveCreds } = await useMultiFileAuthState(AUTH_DIR);

  let version = undefined;
  try {
    const latest = await fetchLatestBaileysVersion();
    if (latest?.version) version = latest.version;
  } catch (_) {}

  const activeSock = makeWASocket({
    ...(version ? { version } : {}),
    logger,
    auth: state,
    printQRInTerminal: false,
    browser: Browsers.ubuntu("Chrome"),
    markOnlineOnConnect: false,
    syncFullHistory: false
  });
  sock = activeSock;

  activeSock.ev.on("creds.update", () => {
    if (myGen !== socketGeneration) return;
    saveCreds().catch(() => {});
  });

  activeSock.ev.on("connection.update", async (update) => {
    if (myGen !== socketGeneration) return;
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
      const rawId = activeSock.user?.id || "";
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
      if (reconnectTimer) clearTimeout(reconnectTimer);
      reconnectTimer = setTimeout(() => {
        if (myGen === socketGeneration) {
          startWhatsAppSocket().catch((err) => console.error("Restart WA error:", err));
        }
      }, 2500);
    }
  });
}

async function deliverEmailOtp({ toEmail, otpCode }) {
  const smtpHost = process.env.SMTP_HOST || "email-smtp.ap-southeast-2.amazonaws.com";
  const smtpPort = Number(process.env.SMTP_PORT || 587);
  const smtpUser = (process.env.SMTP_USER || "").trim();
  const smtpPass = (process.env.SMTP_PASS || "").trim();
  const smtpFrom = process.env.SMTP_FROM || "DriveGuard Safety <noreply@vimsenterprise.com>";

  const subject = `${otpCode} is your DriveGuard Login OTP`;
  const text = `DriveGuard Email Verification\n\nYour 6-digit login OTP is: ${otpCode}\n\nValid for 5 minutes. Do not share this code with anyone.`;
  const html = `
    <div style="font-family:Segoe UI,Roboto,Arial,sans-serif;max-width:480px;margin:0 auto;padding:24px;border-radius:16px;background:#F4F9FF;border:1px solid #DBEAFE;">
      <h2 style="margin:0 0 8px;color:#0F1E36;">DriveGuard Verification</h2>
      <p style="margin:0 0 18px;color:#475569;font-size:14px;">Use the 6-digit verification code below to sign in and set up your driver profile:</p>
      <div style="background:#FFFFFF;border-radius:14px;padding:18px;text-align:center;border:1px solid #BFDBFE;">
        <span style="font-size:30px;font-weight:800;letter-spacing:6px;color:#1E78F0;">${otpCode}</span>
      </div>
      <p style="margin:16px 0 0;color:#64748B;font-size:12px;">Valid for 5 minutes. Do not share this OTP with anyone.</p>
    </div>
  `;

  let primaryErr = null;
  if (smtpUser && smtpPass) {
    try {
      const transporter = nodemailer.createTransport({
        host: smtpHost,
        port: smtpPort,
        secure: smtpPort === 465,
        auth: { user: smtpUser, pass: smtpPass },
        connectionTimeout: 8000,
        greetingTimeout: 8000
      });
      const info = await transporter.sendMail({
        from: smtpFrom,
        to: toEmail,
        subject,
        text,
        html
      });
      return { ok: true, mode: "ses_smtp", messageId: info.messageId };
    } catch (err) {
      primaryErr = err;
    }
  }

  // Secondary Direct MX fallback from SPF-authorized VPS IP (vimsenterprise.com SPF +ip4:194.164.148.104)
  const domain = toEmail.split("@")[1];
  if (domain) {
    const mxRecords = await dns.resolveMx(domain);
    mxRecords.sort((a, b) => a.priority - b.priority);
    if (mxRecords.length > 0) {
      const directTransport = nodemailer.createTransport({
        host: mxRecords[0].exchange,
        port: 25,
        secure: false,
        name: "vimsenterprise.com",
        tls: { rejectUnauthorized: false },
        connectionTimeout: 7000,
        greetingTimeout: 7000
      });
      const info = await directTransport.sendMail({
        from: smtpFrom,
        to: toEmail,
        subject,
        text,
        html
      });
      return { ok: true, mode: "direct_mx_spf", messageId: info.messageId };
    }
  }

  throw primaryErr || new Error("Email delivery failed");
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
        configured_sender_number: DEFAULT_WA_SENDER || null,
        last_pairing_code: lastPairingCode,
        has_qr: !!latestQrDataUrl,
        qr_data_url: latestQrDataUrl
      });
    }

    if (req.method === "POST" && url.pathname === "/reset") {
      isConnected = false;
      senderNumber = null;
      latestQr = null;
      latestQrDataUrl = null;
      lastPairingCode = null;
      destroyActiveSocket();
      clearAuthFolder();
      await startWhatsAppSocket();
      return sendJson(res, 200, { ok: true, message: "WhatsApp auth state reset" });
    }

    if (req.method === "POST" && url.pathname === "/pair") {
      const body = await readJsonBody(req);
      const digits = String(body.phone || DEFAULT_WA_SENDER || "").replace(/\D/g, "");
      if (digits.length < 10) {
        return sendJson(res, 400, { ok: false, error: "Enter full phone number with country code" });
      }
      if (isConnected) {
        return sendJson(res, 200, {
          ok: true,
          already_connected: true,
          sender_number: senderNumber
        });
      }
      latestQr = null;
      clearAuthFolder();
      await startWhatsAppSocket();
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
        pairing_code: formatted,
        qr_data_url: latestQrDataUrl
      });
    }

    if (req.method === "POST" && url.pathname === "/send-otp") {
      const body = await readJsonBody(req);
      let digits = String(body.to_phone || "").replace(/\D/g, "");
      if (digits.length === 10) {
        digits = "91" + digits;
      }
      const otpCode = String(body.otp_code || "").trim();
      if (digits.length < 8 || !otpCode) {
        return sendJson(res, 400, { ok: false, error: "Valid WhatsApp mobile number and OTP required" });
      }
      if (!isConnected || !sock) {
        return sendJson(res, 503, {
          ok: false,
          sender_linked: false,
          error: "WhatsApp sender is reconnecting — please try again in 3 seconds."
        });
      }

      let targetJid = `${digits}@s.whatsapp.net`;
      try {
        const lookup = await sock.onWhatsApp(digits);
        if (Array.isArray(lookup) && lookup.length > 0) {
          if (lookup[0].exists === false) {
            return sendJson(res, 400, {
              ok: false,
              error: `The number +${digits} is not registered on WhatsApp`
            });
          }
          if (lookup[0].jid) targetJid = lookup[0].jid;
        }
      } catch (lookupErr) {
        console.warn("onWhatsApp lookup non-fatal warning:", lookupErr?.message || lookupErr);
      }

      const text =
        `🛡️ *DriveGuard Login OTP*\n\n` +
        `Your 6-digit verification code is: *${otpCode}*\n\n` +
        `Valid for 5 minutes. Do not share this code with anyone.`;

      await sock.sendMessage(targetJid, { text });
      return sendJson(res, 200, {
        ok: true,
        delivered: true,
        sender_number: senderNumber,
        to_jid: targetJid
      });
    }

    if (req.method === "POST" && url.pathname === "/send-email-otp") {
      const body = await readJsonBody(req);
      const toEmail = String(body.to_email || "").trim().toLowerCase();
      const otpCode = String(body.otp_code || "").trim();
      if (!toEmail.includes("@") || !otpCode) {
        return sendJson(res, 400, { ok: false, error: "Valid email and otp_code are required" });
      }
      const mailRes = await deliverEmailOtp({ toEmail, otpCode });
      return sendJson(res, 200, mailRes);
    }

    return sendJson(res, 404, { error: "Not found" });
  } catch (err) {
    console.error("Gateway error:", err);
    return sendJson(res, 500, { ok: false, error: String(err?.message || err) });
  }
});

startWhatsAppSocket().catch((err) => console.error("Initial WA start error:", err));

server.listen(PORT, "0.0.0.0", () => {
  console.log(`DriveGuard WhatsApp + Email OTP Gateway v2.0 listening on 0.0.0.0:${PORT}`);
});
