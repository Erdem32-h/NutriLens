import { exchangeCode, revokeToken } from "./apple-signin.ts";

function equal(actual: unknown, expected: unknown) {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(`${JSON.stringify(actual)} != ${JSON.stringify(expected)}`);
  }
}
async function fails(run: () => Promise<unknown>, part: string) {
  try {
    await run();
  } catch (e) {
    if ((e as Error).message.includes(part)) return;
    throw e;
  }
  throw new Error(`expected a failure with "${part}"`);
}
const b64url = (s: string) =>
  btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const bytes = (s: string) =>
  Uint8Array.from(
    atob(s.replace(/-/g, "+").replace(/_/g, "/")),
    (c) => c.charCodeAt(0),
  );
const idToken = (sub: string) => `x.${b64url(JSON.stringify({ sub }))}.y`;

async function setup(answer: string, status = 200) {
  const pair = await crypto.subtle.generateKey(
    { name: "ECDSA", namedCurve: "P-256" },
    true,
    ["sign", "verify"],
  ) as CryptoKeyPair;
  const der = new Uint8Array(
    await crypto.subtle.exportKey("pkcs8", pair.privateKey),
  );
  const pem = `-----BEGIN PRIVATE KEY-----\\n${
    btoa(String.fromCharCode(...der))
  }\\n-----END PRIVATE KEY-----`;
  Deno.env.set("APPLE_TEAM_ID", "TEAM123456");
  Deno.env.set("APPLE_SIGNIN_KEY_ID", "KEY1234567");
  Deno.env.set("APPLE_SIGNIN_PRIVATE_KEY", pem);
  const calls: { url: string; body: URLSearchParams }[] = [];
  globalThis.fetch = ((url: unknown, init?: RequestInit) => {
    calls.push({ url: String(url), body: init!.body as URLSearchParams });
    return Promise.resolve(new Response(answer, { status }));
  }) as typeof fetch;
  return { calls, publicKey: pair.publicKey };
}

Deno.test("exchanges the code with a client secret Apple accepts", async () => {
  const { calls, publicKey } = await setup(
    JSON.stringify({ refresh_token: "rt", id_token: idToken("001.abc") }),
  );
  equal(await exchangeCode("code", "001.abc"), "rt");
  equal(calls[0].url, "https://appleid.apple.com/auth/token");
  equal(calls[0].body.get("client_id"), "app.nutrilens.ios");
  const [h, p, s] = calls[0].body.get("client_secret")!.split(".");
  const claims = JSON.parse(new TextDecoder().decode(bytes(p)));
  equal([claims.iss, claims.sub, claims.aud], [
    "TEAM123456",
    "app.nutrilens.ios",
    "https://appleid.apple.com",
  ]);
  equal(
    await crypto.subtle.verify(
      { name: "ECDSA", hash: "SHA-256" },
      publicKey,
      bytes(s),
      new TextEncoder().encode(`${h}.${p}`),
    ),
    true,
  );
});
Deno.test("refuses a code from another Apple account", async () => {
  await setup(
    JSON.stringify({ refresh_token: "rt", id_token: idToken("002.other") }),
  );
  await fails(() => exchangeCode("code", "001.abc"), "another Apple account");
});
Deno.test("revokes the refresh token", async () => {
  const { calls } = await setup("");
  await revokeToken("rt");
  equal(calls[0].url, "https://appleid.apple.com/auth/revoke");
  equal(calls[0].body.get("token"), "rt");
});
Deno.test("an Apple error and a missing key both throw", async () => {
  const { calls } = await setup(JSON.stringify({ error: "invalid_grant" }), 400);
  await fails(() => exchangeCode("code", "001.abc"), "invalid_grant");
  Deno.env.set("APPLE_SIGNIN_PRIVATE_KEY", "");
  await fails(() => revokeToken("rt"), "not set");
  equal(calls.length, 1);
});
