import assert from "node:assert/strict";
import { createHmac, randomBytes } from "node:crypto";
import { once } from "node:events";
import { readFileSync } from "node:fs";
import { after, test } from "node:test";
import { Miniflare, convertV4MiniflareOptions } from "miniflare";

const config = JSON.parse(readFileSync("wrangler.jsonc", "utf8"));
const root = randomBytes(32);
const authority = "relay.example.test";
const id = () => randomBytes(24).toString("base64url");
const hmac = (key, message) => createHmac("sha256", key).update(message).digest();
function sign(room, side, at = Date.now(), host = authority, key = root) {
  const nonce = randomBytes(18).toString("base64url");
  const ticket = hmac(key, `serlink-watch-relay/v2/${room}/${side}`);
  const proof = hmac(ticket,
    `serlink-watch-connect/v2/${host}/${room}/${side}/${at}/${nonce}`);
  return `Serlink-V2 ${at}.${nonce}.${proof.toString("base64url")}`;
}

function runtime(secret, limit = 1000) {
  const mf = new Miniflare(convertV4MiniflareOptions({
    cf: false,
    modules: true,
    scriptPath: ".build/worker.js",
    compatibilityDate: config.compatibility_date,
    durableObjects: { ROOMS: { className: "WatchRoom", useSQLite: true } },
    ratelimits: { UPGRADES: { namespace_id: config.ratelimits[0].namespace_id, simple: { limit, period: 60 } } },
    bindings: secret ? { SERLINK_RELAY_KEY: secret } : {},
    verbose: false,
  }));
  after(() => mf.dispose());
  return mf;
}

const mf = runtime(root.toString("base64url"));
const sockets = new Set();
after(() => {
  for (const ws of sockets) if (ws.readyState === 1) ws.close();
});

async function request(room, side, options = {}) {
  const url = `${options.scheme ?? "https"}://${authority}/watch/v2/${room}/${side}${options.suffix ?? ""}`;
  const headers = {
    Upgrade: "websocket",
    Authorization: options.auth ?? sign(room, side),
    ...options.extra,
  };
  if (options.plain) delete headers.Upgrade;
  const result = await (options.worker ?? mf).dispatchFetch(url, { headers, redirect: "manual" });
  if (result.webSocket) {
    result.webSocket.accept();
    sockets.add(result.webSocket);
    result.webSocket.addEventListener("close", () => sockets.delete(result.webSocket));
  }
  return result;
}

async function connect(room, side, options) {
  const result = await request(room, side, options);
  assert.equal(result.status, 101);
  return result.webSocket;
}

function next(ws, event) {
  return once(ws, event, { signal: AbortSignal.timeout(3000) }).then(([e]) => e);
}

const frame = (kind, size = 38) => {
  const data = randomBytes(size);
  data[0] = kind;
  return new Uint8Array(data);
};

test("no redirect, query, cookies, browser origins, subprotocols or unverified upgrades", async () => {
  const room = id();
  const bad = [
    { scheme: "http" }, { suffix: "?auth=hidden" }, { suffix: "/" },
    { plain: true }, { extra: { Origin: "https://elsewhere.example" } },
    { extra: { cookie: "unexpected" } },
    { extra: { "sec-websocket-protocol": "unsupported" } },
    { auth: "" }, { auth: "Bearer " + id() },
    { auth: sign(room, "phone") }, { auth: sign(id(), "mac") },
    { auth: sign(room, "mac", Date.now(), "other.example") },
    { auth: sign(room, "mac", Date.now(), authority, randomBytes(32)) },
    { auth: sign(room, "mac", Date.now() - 45_000) },
    { auth: sign(room, "mac", Date.now() + 45_000) },
  ];
  for (const [i, options] of bad.entries()) {
    const response = await request(room, "mac", options);
    assert.equal(response.status, 403, "case " + i);
    assert.equal(await response.text(), "");
    assert.equal(response.headers.get("cache-control"), "no-store");
  }
  assert.equal((await request(room, "user")).status, 403);
  assert.equal((await request("short", "phone")).status, 403);
});

test("frames stay inside the pair and offline frames are discarded", async () => {
  const room = id();
  const mac = await connect(room, "mac");
  const stranger = await connect(id(), "phone");
  const seen = [];
  stranger.addEventListener("message", (event) => seen.push(event.data));
  mac.send(frame(1));
  await new Promise(resolve => setTimeout(resolve, 40));
  const phone = await connect(room, "phone");
  for (const [sender, receiver, data] of [
    [phone, mac, frame(0, 300)], [mac, phone, frame(1, 131072)],
    [phone, mac, frame(2)], [mac, phone, frame(2)],
  ]) {
    const incoming = next(receiver, "message");
    sender.send(data);
    assert.deepEqual(new Uint8Array((await incoming).data), data);
  }
  assert.deepEqual(seen, []);
});

test("one connection per side, concurrent admission and replay after disconnect", async () => {
  const room = id();
  const original = Date.now();
  const auth = sign(room, "phone", original);
  const results = await Promise.all([request(room, "phone", { auth }), request(room, "phone", { auth })]);
  assert.deepEqual(results.map(r => r.status).sort(), [101, 409]);
  const ws = results.find(r => r.webSocket).webSocket;
  const newer = sign(room, "phone", original + 1);
  assert.equal((await request(room, "phone", { auth: newer })).status, 409);
  const closed = next(ws, "close");
  ws.close();
  await closed;
  assert.equal((await request(room, "phone", { auth })).status, 403);
  assert.equal((await request(room, "phone", { auth: sign(room, "phone", original - 1) })).status, 403);
  assert.equal((await request(room, "phone", { auth: newer })).status, 403);
  await connect(room, "phone", { auth: sign(room, "phone", Math.max(Date.now(), original + 2)) });
});

test("invalid data closes the sender without forwarding it", async () => {
  for (const message of ["text", new Uint8Array(), frame(1, 131073),
    frame(4), frame(1, 2), frame(0)]) {
    const room = id();
    const mac = await connect(room, "mac");
    const phone = await connect(room, "phone");
    let delivered = false;
    phone.addEventListener("message", () => { delivered = true; });
    const closed = next(mac, "close");
    mac.send(message);
    assert.equal((await closed).code, 1008);
    assert.equal(delivered, false);
  }
});

test("rate and byte ceilings close only the sending side", async () => {
  for (const [count, size] of [[65, 29], [9, 131072]]) {
    const room = id();
    const phone = await connect(room, "phone");
    const mac = await connect(room, "mac");
    const closed = next(phone, "close");
    const data = frame(1, size);
    for (let i = 0; i < count; i++) phone.send(data);
    assert.equal((await closed).code, 1008);
    assert.equal(mac.readyState, 1);
  }
});

test("missing operator key fails closed and throttling happens before object access", async () => {
  const missing = runtime(null, 1);
  assert.equal((await request(id(), "phone", { worker: missing })).status, 503);
  assert.equal((await request(id(), "mac", { worker: missing })).status, 429);
});

test("an absent or malformed operator key never causes a permissive fallback", async () => {
  const invalid = runtime("0".repeat(43).slice(0, 42) + "x");
  assert.equal((await request(id(), "mac", { worker: invalid })).status, 503);
});

test("only a bounded enrollment from the phone can cross the relay", async () => {
  for (const size of [1, 1025]) {
    const room = id();
    const phone = await connect(room, "phone");
    const mac = await connect(room, "mac");
    const closed = next(phone, "close");
    phone.send(frame(0, size));
    assert.equal((await closed).code, 1008);
    assert.equal(mac.readyState, 1);
  }
});

test("a full second of terminal output and a status snapshot fit the budget", async () => {
  const room = id();
  const phone = await connect(room, "phone");
  const mac = await connect(room, "mac");
  for (let i = 0; i < 33; i++) {
    const incoming = next(phone, "message");
    const data = i === 32 ? frame(1, 95000) : frame(2, 16640);
    mac.send(data);
    assert.deepEqual(new Uint8Array((await incoming).data), data);
  }
});

test("the room admission limit survives repeated disconnects", async () => {
  const room = id();
  const start = Date.now();
  for (let i = 0; i < 20; i++) {
    const phone = await connect(room, "phone", { auth: sign(room, "phone", start + i) });
    const closed = next(phone, "close");
    phone.close();
    await closed;
  }
  assert.equal((await request(room, "phone", { auth: sign(room, "phone", start + 20) })).status, 429);
  await connect(room, "mac");
});

test("a fresh authenticated connection can reclaim a half-open mobile socket", {
  skip: process.env.SERLINK_TEST_STALE_SOCKET !== "1",
}, async () => {
  const room = id();
  const mac = await connect(room, "mac");
  const lost = await connect(room, "phone");
  const stray = [];
  lost.addEventListener("message", event => stray.push(event.data));
  await new Promise(resolve => setTimeout(resolve, 36_000));
  assert.equal(lost.readyState, 1, "stale client still connected before reclaim");
  assert.equal(mac.readyState, 1, "other peer is still connected");
  // Miniflare can take ten seconds to surface the final close event.
  // The peer switch must take effect immediately, before that event.
  const closed = once(lost, "close", { signal: AbortSignal.timeout(20_000) });
  const live = await connect(room, "phone");
  const received = next(live, "message");
  const data = frame(1);
  mac.send(data);
  assert.deepEqual(new Uint8Array((await received).data), data);
  const replies = [];
  mac.addEventListener("message", event => replies.push(new Uint8Array(event.data)));
  if (lost.readyState === 1) lost.send(frame(1));
  const reply = frame(1);
  const acknowledgment = next(mac, "message");
  live.send(reply);
  assert.deepEqual(new Uint8Array((await acknowledgment).data), reply);
  assert.equal((await closed)[0].code, 1001);
  assert.deepEqual(stray, []);
  assert.deepEqual(replies, [reply]);
});

