import relay, { encode, emptyResponse, signer, type Env } from "./worker";
export { WatchRoom } from "./worker";

// This entry point is exclusively for the hosted service. Deploying the
// self-hosted Worker never enables anonymous ticket issuance.
interface HostedEnv extends Env {
  ENROLLMENTS: RateLimit;
  REGION: RateLimit;
}

const host = "relay.serlink.alkinum.com";

async function enroll(request: Request, env: HostedEnv): Promise<Response> {
  const h = request.headers;
  // No room selector, key, account identifier, client text or redirect.
  // Every request can only create a fresh, independent pair of role tickets.
  if (request.url !== `https://${host}/watch/v2/rooms` ||
      request.method !== "POST" || h.get("x-serlink-enroll") !== "2" ||
      (h.get("content-length") ?? "0") !== "0" ||
      ["authorization", "cookie", "origin", "transfer-encoding", "upgrade"]
        .some(name => h.has(name))) return emptyResponse();

  // workerd can expose a zero-length POST as a stream. Stop at the first
  // chunk instead of collecting a client-controlled request in memory.
  if (request.body && !(await request.body.getReader().read()).done) {
    return emptyResponse();
  }

  if (!(await env.ENROLLMENTS.limit({ key: h.get("cf-connecting-ip") ?? "unknown" })).success ||
      !(await env.REGION.limit({ key: "rooms" })).success) return emptyResponse(429);

  const keys = await signer(env.SERLINK_RELAY_KEY);
  if (!keys) return emptyResponse(503);
  const room = encode(crypto.getRandomValues(new Uint8Array(24)).buffer);
  const [mac, phone] = await Promise.all([keys.ticket(room, "mac"), keys.ticket(room, "phone")]);
  // Stateless issuance. No Durable Object is created until a signed upgrade.
  return Response.json({ version: 2, room, mac: encode(mac), phone: encode(phone) }, {
    status: 201,
    headers: {
      "cache-control": "private, no-store",
      "x-content-type-options": "nosniff",
      "referrer-policy": "no-referrer",
    },
  });
}

export default {
  async fetch(request: Request, env: HostedEnv): Promise<Response> {
    try {
      const url = new URL(request.url);
      if (url.host !== host || (url.protocol !== "https:" && url.protocol !== "wss:")) {
        return emptyResponse();
      }
      if (url.pathname === "/watch/v2/rooms") return await enroll(request, env);
      if (request.url === `https://${host}/healthz` && request.method === "GET" &&
          !request.headers.has("upgrade")) {
        return emptyResponse((await signer(env.SERLINK_RELAY_KEY)) ? 204 : 503);
      }
      return await relay.fetch(request, env);
    } catch {
      return emptyResponse(503);
    }
  },
} satisfies ExportedHandler<HostedEnv>;
