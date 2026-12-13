const encoder = new TextEncoder();
const SESSION_SECONDS = 60 * 60 * 24 * 14;
const PASSWORD_ITERATIONS = 310000;

function response(data, status = 200, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", ...headers }
  });
}

function corsHeaders() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Authorization, Content-Type"
  };
}

function withCors(result) {
  const headers = new Headers(result.headers);
  for (const [key, value] of Object.entries(corsHeaders())) headers.set(key, value);
  return new Response(result.body, { status: result.status, headers });
}

function base64url(bytes) {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function fromBase64url(value) {
  const padded = value.replaceAll("-", "+").replaceAll("_", "/") + "=".repeat((4 - value.length % 4) % 4);
  return Uint8Array.from(atob(padded), character => character.charCodeAt(0));
}

function randomBytes(length) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  return bytes;
}

async function digest(value) {
  return base64url(new Uint8Array(await crypto.subtle.digest("SHA-256", encoder.encode(value))));
}

async function derivePassword(password, salt) {
  const key = await crypto.subtle.importKey("raw", encoder.encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits(
    { name: "PBKDF2", hash: "SHA-256", salt, iterations: PASSWORD_ITERATIONS },
    key,
    256
  );
  return base64url(new Uint8Array(bits));
}

async function createSession(env, userId) {
  const secret = env.SESSION_SIGNING_KEY;
  if (!secret || secret.length < 32) throw new Error("SESSION_SIGNING_KEY must contain at least 32 characters");
  const now = Math.floor(Date.now() / 1000);
  const jti = base64url(randomBytes(24));
  const header = base64url(encoder.encode(JSON.stringify({ alg: "HS256", typ: "JWT" })));
  const payload = base64url(encoder.encode(JSON.stringify({
    sub: userId,
    jti,
    iat: now,
    exp: now + SESSION_SECONDS,
    aud: "gravity"
  })));
  const signingInput = header + "." + payload;
  const key = await crypto.subtle.importKey("raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(signingInput)));
  await env.DB.prepare(
    "INSERT INTO sessions (jti, user_id, expires_at, created_at) VALUES (?, ?, ?, ?)"
  ).bind(jti, userId, now + SESSION_SECONDS, now).run();
  return signingInput + "." + base64url(signature);
}

async function authenticate(request, env) {
  const token = (request.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
  const parts = token.split(".");
  if (parts.length !== 3 || !env.SESSION_SIGNING_KEY) return null;
  const signingInput = parts[0] + "." + parts[1];
  const key = await crypto.subtle.importKey("raw", encoder.encode(env.SESSION_SIGNING_KEY), { name: "HMAC", hash: "SHA-256" }, false, ["verify"]);
  let valid = false;
  try {
    valid = await crypto.subtle.verify("HMAC", key, fromBase64url(parts[2]), encoder.encode(signingInput));
  } catch {
    return null;
  }
  if (!valid) return null;
  let claims;
  try {
    claims = JSON.parse(new TextDecoder().decode(fromBase64url(parts[1])));
  } catch {
    return null;
  }
  const now = Math.floor(Date.now() / 1000);
  if (claims.aud !== "gravity" || !claims.sub || !claims.jti || !Number.isInteger(claims.exp) || claims.exp <= now) return null;
  const session = await env.DB.prepare(
    "SELECT users.id, users.username, users.display_name FROM sessions JOIN users ON users.id = sessions.user_id WHERE sessions.jti = ? AND sessions.user_id = ? AND sessions.revoked_at IS NULL AND sessions.expires_at > ?"
  ).bind(claims.jti, claims.sub, now).first();
  return session ? { ...session, jti: claims.jti } : null;
}

async function rateLimit(env, request, action, identity, limit, windowSeconds) {
  const ip = request.headers.get("CF-Connecting-IP") || "unknown";
  const key = await digest(action + ":" + ip + ":" + identity.toLowerCase());
  const now = Math.floor(Date.now() / 1000);
  const cutoff = now - windowSeconds;
  await env.DB.prepare(
    "INSERT INTO rate_limits (key, window_started_at, count) VALUES (?, ?, 1) ON CONFLICT(key) DO UPDATE SET count = CASE WHEN rate_limits.window_started_at <= ? THEN 1 ELSE rate_limits.count + 1 END, window_started_at = CASE WHEN rate_limits.window_started_at <= ? THEN excluded.window_started_at ELSE rate_limits.window_started_at END"
  ).bind(key, now, cutoff, cutoff).run();
  const row = await env.DB.prepare("SELECT count, window_started_at FROM rate_limits WHERE key = ?").bind(key).first();
  if (now % 3600 === 0) {
    await env.DB.prepare("DELETE FROM rate_limits WHERE window_started_at < ?").bind(now - 86400).run();
    await env.DB.prepare("DELETE FROM sessions WHERE expires_at < ? OR revoked_at < ?").bind(now, now - 86400).run();
    await env.DB.prepare("DELETE FROM multiplayer_tickets WHERE expires_at < ? OR consumed_at < ?").bind(now, now - 86400).run();
  }
  return row.count <= limit;
}

async function jsonBody(request, maximum = 8192) {
  const length = Number(request.headers.get("Content-Length") || 0);
  if (length > maximum) return null;
  const text = await request.text();
  if (text.length > maximum) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

async function register(request, env) {
  const body = await jsonBody(request);
  if (!body || typeof body.username !== "string" || typeof body.password !== "string") return response({ error: "Invalid request." }, 400);
  const username = body.username.trim();
  const normalized = username.toLowerCase();
  const password = body.password;
  const displayName = typeof body.displayName === "string" ? body.displayName.trim() : username;
  if (!/^[A-Za-z0-9_-]{3,20}$/.test(username) || displayName.length < 3 || displayName.length > 24 || /[\\u0000-\\u001f\\u007f]/.test(displayName)) return response({ error: "Username must be 3-20 letters, numbers, underscores or hyphens. Display names must be 3-24 characters." }, 400);
  if (password.length < 12 || password.length > 128) return response({ error: "Password must be between 12 and 128 characters." }, 400);
  if (!(await rateLimit(env, request, "register-ip", "all", 5, 3600)) || !(await rateLimit(env, request, "register", normalized, 4, 3600))) return response({ error: "Too many registration attempts. Try again later." }, 429);
  const salt = randomBytes(16);
  const passwordHash = await derivePassword(password, salt);
  const userId = crypto.randomUUID();
  const now = Math.floor(Date.now() / 1000);
  try {
    await env.DB.prepare(
      "INSERT INTO users (id, username, username_normalized, display_name, password_salt, password_hash, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)"
    ).bind(userId, username, normalized, displayName, base64url(salt), passwordHash, now).run();
  } catch {
    return response({ error: "That username is already taken." }, 409);
  }
  await env.DB.prepare("INSERT INTO account_storage (user_id, used_bytes) VALUES (?, 0)").bind(userId).run();
  const token = await createSession(env, userId);
  return response({ token, expiresIn: SESSION_SECONDS, user: { id: userId, username, displayName } }, 201);
}

async function login(request, env) {
  const body = await jsonBody(request);
  if (!body || typeof body.username !== "string" || typeof body.password !== "string") return response({ error: "Invalid username or password." }, 400);
  const normalized = body.username.trim().toLowerCase();
  if (body.password.length < 1 || body.password.length > 128) return response({ error: "Invalid username or password." }, 401);
  if (!(await rateLimit(env, request, "login-ip", "all", 30, 900)) || !(await rateLimit(env, request, "login", normalized, 10, 900))) return response({ error: "Too many login attempts. Try again later." }, 429);
  const user = await env.DB.prepare(
    "SELECT id, username, display_name, password_salt, password_hash FROM users WHERE username_normalized = ?"
  ).bind(normalized).first();
  if (!user) {
    await derivePassword(body.password.slice(0, 128), randomBytes(16));
    return response({ error: "Invalid username or password." }, 401);
  }
  const actual = await derivePassword(body.password, fromBase64url(user.password_salt));
  if (actual !== user.password_hash) return response({ error: "Invalid username or password." }, 401);
  const token = await createSession(env, user.id);
  return response({ token, expiresIn: SESSION_SECONDS, user: { id: user.id, username: user.username, displayName: user.display_name } });
}

async function createMultiplayerTicket(request, env, user) {
  const body = await jsonBody(request);
  const productUserId = typeof body?.productUserId === "string" ? body.productUserId : "";
  if (!/^[A-Za-z0-9_-]{8,128}$/.test(productUserId)) return response({ error: "Invalid EOS product user ID." }, 400);
  if (!(await rateLimit(env, request, "multiplayer-ticket", user.id, 20, 900))) return response({ error: "Too many multiplayer authentication requests." }, 429);
  const ticket = base64url(randomBytes(32));
  const ticketHash = await digest(ticket);
  const now = Math.floor(Date.now() / 1000);
  await env.DB.prepare(
    "INSERT INTO multiplayer_tickets (ticket_hash, user_id, product_user_id, expires_at, created_at) VALUES (?, ?, ?, ?, ?)"
  ).bind(ticketHash, user.id, productUserId, now + 60, now).run();
  return response({ ticket, expiresIn: 60 });
}

async function verifyMultiplayerTicket(request, env) {
  const body = await jsonBody(request);
  const ticket = typeof body?.ticket === "string" ? body.ticket : "";
  const productUserId = typeof body?.productUserId === "string" ? body.productUserId : "";
  if (ticket.length !== 43 || !/^[A-Za-z0-9_-]{8,128}$/.test(productUserId)) return response({ error: "Invalid multiplayer credentials." }, 401);
  if (!(await rateLimit(env, request, "verify-multiplayer-ticket", productUserId, 30, 900))) return response({ error: "Too many multiplayer authentication attempts." }, 429);
  const ticketHash = await digest(ticket);
  const now = Math.floor(Date.now() / 1000);
  const consumed = await env.DB.prepare(
    "UPDATE multiplayer_tickets SET consumed_at = ? WHERE ticket_hash = ? AND product_user_id = ? AND consumed_at IS NULL AND expires_at > ?"
  ).bind(now, ticketHash, productUserId, now).run();
  if (!consumed.meta.changes) return response({ error: "Multiplayer credentials are invalid or expired." }, 401);
  const row = await env.DB.prepare(
    "SELECT users.id, users.username, users.display_name FROM multiplayer_tickets JOIN users ON users.id = multiplayer_tickets.user_id WHERE multiplayer_tickets.ticket_hash = ? AND multiplayer_tickets.product_user_id = ?"
  ).bind(ticketHash, productUserId).first();
  if (!row) return response({ error: "Multiplayer account was not found." }, 401);
  return response({ user: { id: row.id, username: row.username, displayName: row.display_name } });
}

async function handle(request, env) {
  const url = new URL(request.url);
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeaders() });
  if (url.pathname === "/api/health" && request.method === "GET") return response({ status: "ok" });
  if (url.pathname === "/api/register" && request.method === "POST") return register(request, env);
  if (url.pathname === "/api/login" && request.method === "POST") return login(request, env);
  if (url.pathname === "/api/verify-multiplayer-ticket" && request.method === "POST") return verifyMultiplayerTicket(request, env);
  const user = await authenticate(request, env);
  if (!user) return response({ error: "Authentication required." }, 401);
  if (url.pathname === "/api/me" && request.method === "GET") return response({ user: { id: user.id, username: user.username, displayName: user.display_name } });
  if (url.pathname === "/api/multiplayer-ticket" && request.method === "POST") return createMultiplayerTicket(request, env, user);
  if (url.pathname === "/api/logout" && request.method === "POST") {
    await env.DB.prepare("UPDATE sessions SET revoked_at = ? WHERE jti = ? AND user_id = ? AND revoked_at IS NULL").bind(Math.floor(Date.now() / 1000), user.jti, user.id).run();
    return response({ loggedOut: true });
  }
  return response({ error: "Not found." }, 404);
}

export default {
  async fetch(request, env) {
    try {
      return withCors(await handle(request, env));
    } catch {
      return withCors(response({ error: "The online service encountered an internal error." }, 500));
    }
  }
};
