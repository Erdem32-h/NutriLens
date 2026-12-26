// Sign in with Apple: ends the app's link to the person's Apple account when
// the NutriLens account is deleted (App Store 5.1.1(v), Apple TN3194). The app
// asks for Apple's sheet right before the deletion and sends its one-time code;
// nothing from Apple is stored on our side.
//
// Secrets (function environment):
//   APPLE_TEAM_ID              Apple Developer team id
//   APPLE_SIGNIN_KEY_ID        key with "Sign in with Apple" enabled
//   APPLE_SIGNIN_PRIVATE_KEY   its .p8 contents (\n escapes are fine)

const BASE = "https://appleid.apple.com";
const CLIENT_ID = "app.nutrilens.ios";

const encoder = new TextEncoder();

function env(name: string): string {
  return (Deno.env.get(name) ?? "").replace(/\\n/g, "\n").trim();
}

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

const jsonPart = (value: unknown) =>
  base64url(encoder.encode(JSON.stringify(value)));

async function clientSecret(): Promise<string> {
  const team = env("APPLE_TEAM_ID");
  const keyId = env("APPLE_SIGNIN_KEY_ID");
  const pem = env("APPLE_SIGNIN_PRIVATE_KEY");
  if (!team || !keyId || !pem) throw new Error("Apple sign-in key is not set");
  const der = Uint8Array.from(
    atob(pem.replace(/-----[^-]+-----|\s/g, "")),
    (c) => c.charCodeAt(0),
  );
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${jsonPart({ alg: "ES256", kid: keyId, typ: "JWT" })}.${
    jsonPart({ iss: team, iat: now, exp: now + 300, aud: BASE, sub: CLIENT_ID })
  }`;
  // WebCrypto returns the raw r||s form that JWS ES256 expects.
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    encoder.encode(unsigned),
  );
  return `${unsigned}.${base64url(new Uint8Array(signature))}`;
}

async function post(
  path: string,
  params: Record<string, string>,
): Promise<Record<string, string>> {
  const response = await fetch(`${BASE}${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: CLIENT_ID,
      client_secret: await clientSecret(),
      ...params,
    }),
    signal: AbortSignal.timeout(10_000),
  });
  // /auth/revoke answers 200 with an empty body.
  const body = await response.json().catch(() => ({})) as Record<
    string,
    string
  >;
  if (!response.ok) {
    throw new Error(`Apple ${path}: ${body.error ?? response.status}`);
  }
  return body;
}

/** Turns the one-time code into a refresh token. [appleId] is the Apple id of
 * the account; a code from another Apple account is refused. */
export async function exchangeCode(
  code: string,
  appleId: string,
): Promise<string> {
  const body = await post("/auth/token", {
    grant_type: "authorization_code",
    code,
  });
  if (!body.refresh_token || !body.id_token) {
    throw new Error("Apple sent no token");
  }
  // The id token came straight from Apple over TLS.
  const payload = body.id_token.split(".")[1].replace(/-/g, "+")
    .replace(/_/g, "/");
  if (JSON.parse(atob(payload)).sub !== appleId) {
    throw new Error("The code belongs to another Apple account");
  }
  return body.refresh_token;
}

export async function revokeToken(refreshToken: string): Promise<void> {
  await post("/auth/revoke", {
    token: refreshToken,
    token_type_hint: "refresh_token",
  });
}
