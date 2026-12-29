import assert from "node:assert/strict";
import { createHmac, randomBytes } from "node:crypto";
import { once } from "node:events";
import { readFileSync } from "node:fs";
import { after, test } from "node:test";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";

const config = JSON.parse(readFileSync("wrangler.official.jsonc", "utf8"));
const host = "relay.serlink.alkinum.com";
const base = "https://" + host;
const endpoint = base + "/watch/v2/rooms";
const secret = randomBytes(32);
const enrollment = { "X-Serlink-Enroll": "2" };

function runtime({ key = secret.toString("base64url"), limits = {}, hosted = true } = {}) {
  const mf = new Miniflare(convertV4MiniflareOptions({
    cf: false,
    modules: true,
    scriptPath: hosted ? ".build/official/official.js" : ".build/worker.js",
    compatibilityDate: config.compatibility_date,
    durableObjects: { ROOMS: { className: "WatchRoom", useSQLite: true } },
    ratelimits: Object.fromEntries(config.ratelimits.map(({ name, namespace_id }) => [
      name, { namespace_id, simple: { limit: limits[name] ?? 1000, period: 60 } },
    ])),
    bindings: { SERLINK_RELAY_KEY: key },
    verbose: false,
  }));
  after(() => mf.dispose());
  return mf;
}

const mf = runtime();
const issue = (worker = mf, options = {}, url = endpoint) =>
  worker.dispatchFetch(url, { method: "POST", headers: enrollment, redirect: "manual", ...options });
const hmac = (key, text) => createHmac("sha256", key).update(text).digest("base64url");

async function open(room, side, ticket) {
  const nonce = randomBytes(18).toString("base64url");
  const at = Date.now();
  const proof = hmac(Buffer.from(ticket, "base64url"),
    ["serlink-watch-connect", "v2", host, room, side, at, nonce].join("/"));
  const resp = await mf.dispatchFetch([base, "watch", "v2", room, side].join("/"), {
    headers: { Upgrade: "websocket", Authorization: "Serlink-V2 " + [at, nonce, proof].join(".") },
  });
  if (resp.webSocket) resp.webSocket.accept();
  return resp;
}

test("only the explicit hosted deployment offers new rooms", async () => {
  assert.equal(config.workers_dev, false);
  assert.equal(config.preview_urls, false);
  assert.equal(config.observability.enabled, false);
  assert.deepEqual(config.routes, [{ pattern: host, custom_domain: true }]);
  assert.deepEqual(config.secrets.required, ["SERLINK_RELAY_KEY"]);
  assert.equal((await issue(runtime({ hosted: false }))).status, 403);
  const health = await mf.dispatchFetch(base + "/healthz");
  assert.equal(health.status, 204);
  assert.equal(health.headers.get("cache-control"), "no-store");
  assert.equal(await health.text(), "");
  const broken = runtime({ key: "invalid" });
  assert.equal((await issue(broken)).status, 503);
  assert.equal((await broken.dispatchFetch(base + "/healthz")).status, 503);
});

test("issuance accepts no room selector, client data, browser origin or alternate host", async () => {
  for (const [init, url] of [
    [{ method: "GET" }], [{ headers: {} }], [{ headers: { "x-serlink-enroll": "1" } }],
    [{ headers: { ...enrollment, Origin: base } }], [{ headers: { ...enrollment, Cookie: "a=b" } }],
    [{ headers: { ...enrollment, Authorization: "unneeded" } }], [{ body: "choose-room" }],
    [{}, endpoint + "?room=chosen"], [{}, endpoint + "/"], [{}, endpoint.replace("https:", "http:")],
    [{}, endpoint.replace(host, "other.example")], [{}, endpoint.replace(host, host + ".example")],
  ]) {
    const res = await issue(mf, init, url);
    assert.equal(res.status, 403, JSON.stringify([init, url]));
    assert.equal(await res.text(), "");
  }
});

test("fresh scoped tickets let the two devices exchange frames only for their own roles and room", async () => {
  const res = await issue();
  assert.equal(res.status, 201);
  assert.match(res.headers.get("cache-control"), /no-store/);
  assert.equal(res.headers.get("access-control-allow-origin"), null);
  assert.equal(res.headers.get("set-cookie"), null);
  const pair = await res.json();
  assert.deepEqual(Object.keys(pair).sort(), ["mac", "phone", "room", "version"]);
  assert.equal(pair.version, 2);
  assert.match(pair.room, /^[\w-]{32}$/);
  for (const side of ["mac", "phone"]) {
    assert.equal(pair[side], hmac(secret, "serlink-watch-relay/v2/" + pair.room + "/" + side));
  }
  const second = await (await issue()).json();
  assert.notEqual(pair.room, second.room);
  assert.notEqual(pair.mac, pair.phone);
  assert.equal((await open(pair.room, "mac", pair.phone)).status, 403);
  assert.equal((await open(pair.room, "phone", second.phone)).status, 403);
  const sockets = [];
  try {
    for (const side of ["mac", "phone"]) {
      const socket = await open(pair.room, side, pair[side]);
      assert.equal(socket.status, 101);
      sockets.push(socket.webSocket);
    }
    for (const [from, to] of [[0, 1], [1, 0]]) {
      const frame = randomBytes(48);
      frame[0] = 1;
      const incoming = once(sockets[to], "message", { signal: AbortSignal.timeout(3000) });
      sockets[from].send(new Uint8Array(frame));
      const [event] = await incoming;
      assert.deepEqual(Buffer.from(event.data), frame);
    }
  } finally {
    for (const socket of sockets) socket.close();
  }
});

test("both client and regional rate limits fail closed", async () => {
  for (const name of ["ENROLLMENTS", "REGION"]) {
    const limited = runtime({ limits: { [name]: 1 } });
    assert.equal((await issue(limited)).status, 201);
    const res = await issue(limited);
    assert.equal(res.status, 429);
    assert.equal(await res.text(), "");
  }
});
