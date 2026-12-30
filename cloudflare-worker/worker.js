/**
 * Free, zero-card Cloudflare Worker for sending closed-app incoming calls
 * and chat message notifications via Firebase Cloud Messaging HTTP v1 API.
 *
 * Required Worker Secrets (set in Cloudflare Dashboard -> Settings -> Variables & Secrets):
 * - GOOGLE_SERVICE_ACCOUNT_JSON : full JSON contents of your Firebase Service Account key
 * - FIREBASE_WEB_API_KEY        : your Firebase Web API key (from google-services.json / Firebase Console)
 */

let cachedAccessToken = null;
let cachedTokenExpiry = 0;

function base64UrlEncode(input) {
  const bytes =
    typeof input === "string" ? new TextEncoder().encode(input) : new Uint8Array(input);
  let binary = "";
  for (let i = 0; i < bytes.byteLength; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem) {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getGoogleAccessToken(sa) {
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedAccessToken && nowSec < cachedTokenExpiry - 120) {
    return cachedAccessToken;
  }

  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope:
        "https://www.googleapis.com/auth/firebase.messaging https://www.googleapis.com/auth/datastore",
      aud: "https://oauth2.googleapis.com/token",
      iat: nowSec,
      exp: nowSec + 3600,
    })
  );

  const signingInput = `${header}.${claim}`;
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput)
  );
  const jwt = `${signingInput}.${base64UrlEncode(signature)}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!res.ok) {
    throw new Error(`OAuth token error: ${res.status} ${await res.text()}`);
  }
  const data = await res.json();
  cachedAccessToken = data.access_token;
  cachedTokenExpiry = nowSec + (data.expires_in || 3600);
  return cachedAccessToken;
}

let cachedJwks = null;
let cachedJwksExpiry = 0;

function base64UrlDecodeToBytes(str) {
  const padded = str.replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(str.length / 4) * 4, "=");
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

async function getFirebasePublicJwks() {
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedJwks && nowSec < cachedJwksExpiry) {
    return cachedJwks;
  }
  const res = await fetch(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"
  );
  if (!res.ok) {
    throw new Error(`Failed to load Firebase JWKs: ${res.status}`);
  }
  const data = await res.json();
  cachedJwks = data.keys || [];
  cachedJwksExpiry = nowSec + 3600;
  return cachedJwks;
}

async function verifyFirebaseIdToken(idToken, projectId) {
  try {
    const parts = idToken.split(".");
    if (parts.length !== 3) return null;
    const header = JSON.parse(new TextDecoder().decode(base64UrlDecodeToBytes(parts[0])));
    const payload = JSON.parse(new TextDecoder().decode(base64UrlDecodeToBytes(parts[1])));
    const nowSec = Math.floor(Date.now() / 1000);

    if (payload.aud !== projectId) {
      console.log("AUTH_BAD_AUD", payload.aud, "expected", projectId);
      return null;
    }
    if (payload.iss !== `https://securetoken.google.com/${projectId}`) {
      console.log("AUTH_BAD_ISS", payload.iss);
      return null;
    }
    if (!payload.exp || payload.exp < nowSec) {
      console.log("AUTH_EXPIRED");
      return null;
    }

    const jwks = await getFirebasePublicJwks();
    const jwk = jwks.find((k) => k.kid === header.kid);
    if (!jwk) {
      console.log("AUTH_KID_NOT_FOUND", header.kid);
      return null;
    }

    const key = await crypto.subtle.importKey(
      "jwk",
      jwk,
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["verify"]
    );
    const valid = await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      key,
      base64UrlDecodeToBytes(parts[2]),
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`)
    );
    if (!valid) {
      console.log("AUTH_BAD_SIG");
      return null;
    }
    return payload.user_id || payload.sub || null;
  } catch (err) {
    console.log("AUTH_VERIFY_ERR", String(err?.message || err));
    return null;
  }
}

async function getUserTokens(projectId, accessToken, targetUid) {
  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/user_tokens/${encodeURIComponent(targetUid)}`;
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (!res.ok) return [];
  const doc = await res.json();
  const values = doc.fields?.tokens?.arrayValue?.values || [];
  return values.map((v) => v.stringValue).filter((t) => typeof t === "string" && t.length > 0);
}

async function sendFcm(projectId, accessToken, token, messageBody) {
  const url = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
  const res = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ message: { token, ...messageBody } }),
  });
  if (!res.ok) {
    console.log("FCM_ERROR", res.status, await res.text());
  }
  return { ok: res.ok, status: res.status };
}

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Headers": "Content-Type, Authorization",
      "Access-Control-Allow-Methods": "POST, OPTIONS, GET",
    },
  });
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return jsonResponse({}, 204);
    }
    if (request.method === "GET") {
      return jsonResponse({ ok: true, service: "service-companion-push" });
    }
    if (request.method !== "POST") {
      return jsonResponse({ error: "Method not allowed" }, 405);
    }

    try {
      const authHeader = request.headers.get("Authorization") || "";
      const idToken = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
      if (!idToken) {
        return jsonResponse({ error: "Missing Authorization Bearer token" }, 401);
      }

      if (!env.GOOGLE_SERVICE_ACCOUNT_JSON) {
        return jsonResponse({ error: "Worker secrets are not configured" }, 500);
      }

      const sa = JSON.parse(env.GOOGLE_SERVICE_ACCOUNT_JSON);
      const projectId = sa.project_id;

      const senderUid = await verifyFirebaseIdToken(idToken, projectId);
      if (!senderUid) {
        return jsonResponse({ error: "Invalid Firebase ID token" }, 401);
      }

      const body = await request.json();
      const targetUid = String(body.targetUid || "").trim();
      const type = String(body.type || "").trim();
      if (!targetUid || !type) {
        return jsonResponse({ error: "Missing targetUid or type" }, 400);
      }

      const accessToken = await getGoogleAccessToken(sa);
      const tokens = await getUserTokens(projectId, accessToken, targetUid);

      if (tokens.length === 0) {
        console.log("PUSH_NO_TOKENS", { type, targetUid });
        return jsonResponse({ ok: true, sent: 0, reason: "no_tokens" });
      }

      const rawPhoto = String(body.callerPhoto || "");
      const safePhoto =
        (rawPhoto.startsWith("https://") || rawPhoto.startsWith("http://")) &&
        rawPhoto.length <= 500
          ? rawPhoto
          : "";

      let messageBody;
      if (type === "incoming_call") {
        messageBody = {
          data: {
            type: "incoming_call",
            callId: String(body.callId || ""),
            callerId: senderUid,
            callerName: String(body.callerName || "Colleague").slice(0, 80),
            callerPhoto: safePhoto,
            calleeId: targetUid,
            isVideo: body.isVideo ? "true" : "false",
          },
          android: {
            priority: "HIGH",
            ttl: "45s",
          },
        };
      } else if (type === "call_ended") {
        messageBody = {
          data: {
            type: "call_ended",
            callId: String(body.callId || ""),
          },
          android: { priority: "HIGH" },
        };
      } else if (type === "chat_message") {
        const senderName = String(body.senderName || "Colleague");
        const preview = String(body.preview || "New message").slice(0, 140);
        messageBody = {
          notification: {
            title: senderName,
            body: preview,
          },
          data: {
            type: "chat_message",
            chatId: String(body.chatId || ""),
            senderId: senderUid,
            senderName,
            body: preview,
          },
          android: {
            priority: "HIGH",
            notification: {
              channel_id: "chat_messages_channel",
              sound: "default",
            },
          },
        };
      } else {
        return jsonResponse({ error: `Unsupported type: ${type}` }, 400);
      }

      const results = await Promise.all(
        tokens.map((t) => sendFcm(projectId, accessToken, t, messageBody))
      );
      const sent = results.filter((r) => r.ok).length;
      return jsonResponse({ ok: true, sent, total: tokens.length });
    } catch (err) {
      return jsonResponse({ error: String(err?.message || err) }, 500);
    }
  },
};
