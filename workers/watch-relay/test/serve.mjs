// The Flutter interoperability test owns this ephemeral workerd process.
// It provides disposable TLS and HMAC material through stdin, never argv.
import { Miniflare, convertV4MiniflareOptions } from "miniflare";
import { readFileSync } from "node:fs";
import { createInterface } from "node:readline";

const input = createInterface({ input: process.stdin });
const config = JSON.parse(readFileSync("wrangler.jsonc", "utf8"));
const lines = input[Symbol.asyncIterator]();
const { cert, key, secret } = JSON.parse((await lines.next()).value);
const mf = new Miniflare(convertV4MiniflareOptions({
  host: "127.0.0.1",
  port: 0,
  https: true,
  httpsCert: readFileSync(cert, "utf8"),
  httpsKey: readFileSync(key, "utf8"),
  modules: true,
  scriptPath: ".build/worker.js",
  compatibilityDate: config.compatibility_date,
  durableObjects: { ROOMS: { className: "WatchRoom", useSQLite: true } },
  ratelimits: { UPGRADES: {
    namespace_id: config.ratelimits[0].namespace_id,
    simple: config.ratelimits[0].simple,
  } },
  bindings: { SERLINK_RELAY_KEY: secret },
  cf: false,
}));
try {
  const address = await mf.ready;
  if (address.hostname !== "127.0.0.1" || address.protocol !== "https:") {
    throw Error("The isolated HTTPS listener is unavailable: " + address.origin);
  }
  console.log("wss://" + address.host);
  await lines.next();
} finally {
  input.close();
  await mf.dispose();
}
