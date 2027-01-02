const JWKS_URL = "https://api.epicgames.dev/auth/v1/oauth/jwks";
let jwksCache;
let jwksFetchedAt = 0;

function response(data, status = 200) {
    return new Response(JSON.stringify(data), {
        status,
        headers: {
            "content-type": "application/json; charset=utf-8",
            "cache-control": "no-store",
            "access-control-allow-origin": "*",
            "access-control-allow-methods": "GET, POST, OPTIONS",
            "access-control-allow-headers": "authorization, content-type"
        }
    });
}

function decodeBase64Url(value) {
    const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
    const padded = normalized + "=".repeat((4 - normalized.length % 4) % 4);
    return Uint8Array.from(atob(padded), character => character.charCodeAt(0));
}

function decodeJsonPart(value) {
    return JSON.parse(new TextDecoder().decode(decodeBase64Url(value)));
}

async function getJwks(forceRefresh = false) {
    if (!forceRefresh && jwksCache && Date.now() - jwksFetchedAt < 3600000) return jwksCache;
    const result = await fetch(JWKS_URL, { cf: { cacheTtl: forceRefresh ? 60 : 3600, cacheEverything: true } });
    if (!result.ok) throw new Error("EOS signing keys are unavailable");
    jwksCache = await result.json();
    jwksFetchedAt = Date.now();
    return jwksCache;
}

async function verifyIdentityToken(request, env) {
    const authorization = request.headers.get("authorization") || "";
    if (!authorization.startsWith("Bearer ")) throw new Error("Authentication required");
    const token = authorization.slice(7).trim();
    if (token.length > 16384) throw new Error("Invalid identity token");
    const parts = token.split(".");
    if (parts.length !== 3) throw new Error("Invalid identity token");
    const header = decodeJsonPart(parts[0]);
    const claims = decodeJsonPart(parts[1]);
    if (!header || typeof header !== "object" || !claims || typeof claims !== "object") throw new Error("Invalid identity token");
    if (header.alg !== "RS256" || typeof header.kid !== "string" || !header.kid) throw new Error("Unsupported identity token");
    let jwks = await getJwks();
    let jwk = jwks.keys.find(key => key.kid === header.kid && key.kty === "RSA");
    if (!jwk) {
        jwks = await getJwks(true);
        jwk = jwks.keys.find(key => key.kid === header.kid && key.kty === "RSA");
    }
    if (!jwk || (jwk.use && jwk.use !== "sig") || (jwk.alg && jwk.alg !== "RS256")) throw new Error("Unknown EOS signing key");
    const key = await crypto.subtle.importKey(
        "jwk",
        jwk,
        { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
        false,
        ["verify"]
    );
    const signature = decodeBase64Url(parts[2]);
    const signedContent = new TextEncoder().encode(parts[0] + "." + parts[1]);
    const valid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, signature, signedContent);
    const now = Math.floor(Date.now() / 1000);
    const audiences = Array.isArray(claims.aud) ? claims.aud : [claims.aud];
    if (!valid || !audiences.includes(env.EOS_CLIENT_ID)) throw new Error("Identity token verification failed");
    let issuerOrigin = "";
    try {
        issuerOrigin = new URL(claims.iss).origin;
    } catch {
        throw new Error("Invalid token issuer");
    }
    if (issuerOrigin !== "https://api.epicgames.dev") throw new Error("Invalid token issuer");
    if (!Number.isInteger(claims.iat) || claims.iat > now + 60 || !Number.isInteger(claims.exp) || claims.exp <= now) throw new Error("Expired or invalid identity token");
    if (claims.nbf !== undefined && (!Number.isInteger(claims.nbf) || claims.nbf > now + 60)) throw new Error("Identity token is not yet valid");
    if (claims.pfpid !== env.EOS_PRODUCT_ID || claims.pfsid !== env.EOS_SANDBOX_ID || claims.pfdid !== env.EOS_DEPLOYMENT_ID) throw new Error("Identity token belongs to another EOS deployment");
    if (typeof claims.sub !== "string" || claims.sub.length < 8 || claims.sub.length > 128) throw new Error("Invalid product user identity");
    return claims;
}

async function getRole(env, productUserId) {
    if (productUserId === env.OWNER_PRODUCT_USER_ID) return "owner";
    const admin = await env.DB.prepare("SELECT 1 FROM admins WHERE product_user_id = ?").bind(productUserId).first();
    return admin ? "admin" : "player";
}

async function getActiveBan(env, productUserId, now) {
    const ban = await env.DB.prepare(
        "SELECT issued_by, reason, created_at, expires_at FROM bans WHERE product_user_id = ? AND (expires_at IS NULL OR expires_at > ?)"
    ).bind(productUserId, now).first();
    return ban || null;
}

async function requireModerator(env, claims, ownerOnly = false) {
    const role = await getRole(env, claims.sub);
    if (role !== "owner" && role !== "admin") throw new Error("Moderator permission required");
    if (ownerOnly && role !== "owner") throw new Error("Owner permission required");
    return role;
}

async function handleSession(env, claims) {
    const now = Math.floor(Date.now() / 1000);
    await env.DB.prepare(
        "INSERT INTO accounts (product_user_id, first_seen_at, last_seen_at) VALUES (?, ?, ?) ON CONFLICT(product_user_id) DO UPDATE SET last_seen_at = excluded.last_seen_at"
    ).bind(claims.sub, now, now).run();
    const role = await getRole(env, claims.sub);
    const ban = await getActiveBan(env, claims.sub, now);
    if (ban) return response({ authenticated: true, allowed: false, role, ban }, 403);
    return response({ authenticated: true, allowed: true, role });
}

async function handleBan(request, env, claims) {
    const role = await requireModerator(env, claims);
    const body = await request.json();
    const target = String(body.product_user_id || "").trim();
    const reason = String(body.reason || "No reason supplied").trim().slice(0, 500);
    if (target.length < 8 || target.length > 128 || target === env.OWNER_PRODUCT_USER_ID) return response({ error: "Invalid target identity" }, 400);
    const permanent = body.permanent === true;
    if (permanent && role !== "owner") return response({ error: "Only the owner can issue permanent bans" }, 403);
    const requestedSeconds = Number(body.duration_seconds || 0);
    const duration = permanent ? 0 : Math.max(60, Math.min(role === "owner" ? 31536000 : 604800, Number.isFinite(requestedSeconds) ? requestedSeconds : 3600));
    const now = Math.floor(Date.now() / 1000);
    const expiresAt = permanent ? null : now + duration;
    await env.DB.prepare(
        "INSERT INTO bans (product_user_id, issued_by, reason, created_at, expires_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT(product_user_id) DO UPDATE SET issued_by = excluded.issued_by, reason = excluded.reason, created_at = excluded.created_at, expires_at = excluded.expires_at"
    ).bind(target, claims.sub, reason, now, expiresAt).run();
    await env.DB.prepare(
        "INSERT INTO moderation_log (actor_product_user_id, target_product_user_id, action, reason, created_at, expires_at) VALUES (?, ?, ?, ?, ?, ?)"
    ).bind(claims.sub, target, permanent ? "permanent_ban" : "temporary_ban", reason, now, expiresAt).run();
    return response({ success: true, permanent, expires_at: expiresAt });
}

async function handleUnban(request, env, claims) {
    await requireModerator(env, claims, true);
    const body = await request.json();
    const target = String(body.product_user_id || "").trim();
    if (target.length < 8 || target.length > 128) return response({ error: "Invalid target identity" }, 400);
    const now = Math.floor(Date.now() / 1000);
    await env.DB.prepare("DELETE FROM bans WHERE product_user_id = ?").bind(target).run();
    await env.DB.prepare(
        "INSERT INTO moderation_log (actor_product_user_id, target_product_user_id, action, reason, created_at) VALUES (?, ?, 'unban', ?, ?)"
    ).bind(claims.sub, target, String(body.reason || "").slice(0, 500), now).run();
    return response({ success: true });
}

async function handleAdmin(request, env, claims, remove = false) {
    await requireModerator(env, claims, true);
    const body = await request.json();
    const target = String(body.product_user_id || "").trim();
    if (target.length < 8 || target.length > 128 || target === env.OWNER_PRODUCT_USER_ID) return response({ error: "Invalid target identity" }, 400);
    const now = Math.floor(Date.now() / 1000);
    if (remove) {
        await env.DB.prepare("DELETE FROM admins WHERE product_user_id = ?").bind(target).run();
    } else {
        await env.DB.prepare(
            "INSERT INTO admins (product_user_id, created_by, created_at) VALUES (?, ?, ?) ON CONFLICT(product_user_id) DO NOTHING"
        ).bind(target, claims.sub, now).run();
    }
    await env.DB.prepare(
        "INSERT INTO moderation_log (actor_product_user_id, target_product_user_id, action, reason, created_at) VALUES (?, ?, ?, ?, ?)"
    ).bind(claims.sub, target, remove ? "admin_removed" : "admin_granted", "", now).run();
    return response({ success: true });
}

async function handleBanStatus(url, env) {
    const target = String(url.searchParams.get("product_user_id") || "").trim();
    if (target.length < 8 || target.length > 128) return response({ error: "Invalid target identity" }, 400);
    const ban = await getActiveBan(env, target, Math.floor(Date.now() / 1000));
    return response({ banned: !!ban, ban });
}

async function handleBanList(env, claims) {
    await requireModerator(env, claims);
    const rows = await env.DB.prepare(
        "SELECT product_user_id, issued_by, reason, created_at, expires_at FROM bans ORDER BY created_at DESC LIMIT 200"
    ).all();
    return response({ bans: rows.results || [] });
}

async function handleAudit(env, claims) {
    await requireModerator(env, claims);
    const rows = await env.DB.prepare(
        "SELECT actor_product_user_id, target_product_user_id, action, reason, created_at, expires_at FROM moderation_log ORDER BY id DESC LIMIT 200"
    ).all();
    return response({ entries: rows.results || [] });
}

export default {
    async fetch(request, env) {
        if (request.method === "OPTIONS") return response({});
        const url = new URL(request.url);
        if (url.pathname === "/health" && request.method === "GET") return response({ status: "ok" });
        if (!url.pathname.startsWith("/v1/")) return response({ error: "Not found" }, 404);
        try {
            const claims = await verifyIdentityToken(request, env);
            if (request.method === "POST" && url.pathname === "/v1/session") return await handleSession(env, claims);
            if (request.method === "POST" && url.pathname === "/v1/moderation/ban") return await handleBan(request, env, claims);
            if (request.method === "POST" && url.pathname === "/v1/moderation/unban") return await handleUnban(request, env, claims);
            if (request.method === "POST" && url.pathname === "/v1/moderation/admin") return await handleAdmin(request, env, claims, false);
            if (request.method === "POST" && url.pathname === "/v1/moderation/remove-admin") return await handleAdmin(request, env, claims, true);
            if (request.method === "GET" && url.pathname === "/v1/moderation/ban-status") return await handleBanStatus(url, env);
            if (request.method === "GET" && url.pathname === "/v1/moderation/bans") return await handleBanList(env, claims);
            if (request.method === "GET" && url.pathname === "/v1/moderation/audit") return await handleAudit(env, claims);
            return response({ error: "Not found" }, 404);
        } catch (error) {
            const message = String(error && error.message || "Request failed");
            const permissionFailure = message.includes("permission") || message.includes("Owner") || message.includes("Moderator");
            const authenticationFailure = [
                "Authentication required",
                "Invalid identity token",
                "Unsupported identity token",
                "Unknown EOS signing key",
                "Identity token verification failed",
                "Invalid token issuer",
                "Expired or invalid identity token",
                "Identity token is not yet valid",
                "Identity token belongs to another EOS deployment",
                "Invalid product user identity"
            ].includes(message);
            const status = permissionFailure ? 403 : authenticationFailure ? 401 : error instanceof SyntaxError ? 400 : 500;
            return response({ error: status === 500 ? "Moderation service unavailable" : message }, status);
        }
    }
};
