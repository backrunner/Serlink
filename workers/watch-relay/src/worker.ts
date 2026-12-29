import { DurableObject } from "cloudflare:workers";

export interface Env {
  SERLINK_RELAY_KEY: string;
  ROOMS: DurableObjectNamespace<WatchRoom>;
  UPGRADES: RateLimit;
}

type Side = "mac" | "phone";
const maxSkew = 30_000;
const maxAge = 25 * 60 * 60_000;
const maxFrame = 128 * 1024;
// A mobile network change can leave the old TCP connection half-open.
// Two missed 15-second heartbeats plus a little room for jitter.
const staleAfter = 35_000;
const encoder = new TextEncoder();
const algorithm = { name: "HMAC", hash: "SHA-256" };

export function emptyResponse(status = 403): Response {
  return new Response(null, { status, headers: { "cache-control": "no-store" } });
}

export function encode(bytes: ArrayBuffer): string {
  return btoa(String.fromCharCode(...new Uint8Array(bytes)))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function decodeKey(value: string): ArrayBuffer | null {
  if (typeof value !== "string" || !/^[a-zA-Z0-9_-]{43}$/.test(value)) return null;
  const raw = atob(value.replaceAll("-", "+").replaceAll("_", "/") + "=");
  const bytes = Uint8Array.from(raw, (ch) => ch.charCodeAt(0));
  return encode(bytes.buffer) === value ? bytes.buffer : null;
}

export async function signer(value: string) {
  const secret = decodeKey(value);
  if (!secret) return null;
  const root = await crypto.subtle.importKey("raw", secret, algorithm, false, ["sign"]);
  const derive = (text: string) => crypto.subtle.sign("HMAC", root, encoder.encode(text));
  return {
    ticket: (room: string, side: Side) => derive(`serlink-watch-relay/v2/${room}/${side}`),
    partition: (host: string, room: string) => derive(`serlink-watch-partition/v2/${host}/${room}`),
  };
}

async function upgrade(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  const { headers } = request;
  const path = /^\/watch\/v2\/([A-Za-z0-9_-]{32})\/(mac|phone)$/.exec(url.pathname);
  if (!path || (url.protocol !== "https:" && url.protocol !== "wss:") ||
      request.method !== "GET" || url.href !== url.origin + url.pathname ||
      headers.get("upgrade")?.toLowerCase() !== "websocket" ||
      headers.has("origin") || headers.has("sec-websocket-protocol") ||
      headers.has("cookie") || headers.has("transfer-encoding") ||
      (headers.get("content-length") ?? "0") !== "0") return emptyResponse();

  const limit = await env.UPGRADES.limit({
    key: headers.get("cf-connecting-ip") ?? "unknown",
  });
  if (!limit.success) return emptyResponse(429);
  const keys = await signer(env.SERLINK_RELAY_KEY);
  if (!keys) return emptyResponse(503);
  const auth = /^Serlink-V2 ([0-9]{13})\.([a-zA-Z0-9_-]{24})\.([a-zA-Z0-9_-]{43})$/
    .exec(headers.get("authorization") ?? "");
  if (!auth || Math.abs(Date.now() - Number(auth[1])) > maxSkew) return emptyResponse();
  const proof = decodeKey(auth[3]!);
  if (!proof) return emptyResponse();

  const room = path[1]!;
  const side = path[2] as Side;
  const ticket = await keys.ticket(room, side);
  const verifier = await crypto.subtle.importKey("raw", ticket, algorithm, false, ["verify"]);
  const signed = `serlink-watch-connect/v2/${url.host}/${room}/${side}/${auth[1]}/${auth[2]}`;
  if (!await crypto.subtle.verify("HMAC", verifier, proof, encoder.encode(signed))) {
    return emptyResponse();
  }

  // Authenticate at the edge, before allocating an object. A new operator
  // secret gets its own namespace. Never forward the client's headers or URL.
  const id = await keys.partition(url.host, room);
  const stub = env.ROOMS.getByName(encode(id));
  return stub.fetch(`https://room.internal/${side}/${auth[1]}`, {
    headers: { Upgrade: "websocket" },
  });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    try {
      return await upgrade(request, env);
    } catch {
      // Don't include provider errors, request paths or credentials in replies.
      return emptyResponse(503);
    }
  },
} satisfies ExportedHandler<Env>;

interface Admission {
  issued: number;
  window: number;
  opens: number;
  until: number;
}

interface Connection {
  side: Side;
  lastFrame: number;
  until: number;
  window: number;
  frames: number;
  bytes: number;
}

export class WatchRoom extends DurableObject<Env> {
  private current(side: Side): WebSocket | undefined {
    for (const ws of this.ctx.getWebSockets(side)) {
      if (ws.readyState !== WebSocket.OPEN) continue;
      const state = ws.deserializeAttachment() as Connection | null;
      // Alarms may arrive late. Enforce expiry on both sides of every send.
      if (state?.side === side && state.until > Date.now()) return ws;
      ws.close(1001);
    }
    return undefined;
  }

  async fetch(request: Request): Promise<Response> {
    const route = /^https:\/\/room\.internal\/(mac|phone)\/([0-9]{13})$/.exec(request.url);
    if (!route || request.headers.get("upgrade")?.toLowerCase() !== "websocket") {
      return emptyResponse();
    }
    const side = route[1] as Side;
    const issued = Number(route[2]);
    const now = Date.now();
    if (Math.abs(now - issued) > maxSkew) return emptyResponse();

    // Synchronous SQLite KV operations are isolated within this object.
    // The high-water mark survives disconnects and object hibernation.
    const kv = this.ctx.storage.kv;
    const prior = kv.get<Admission>(side);
    const previous = this.current(side);
    if (prior && issued <= prior.issued) return emptyResponse(previous ? 409 : 403);
    const recent = prior && now - prior.window < 60_000;
    const opens = recent ? prior.opens + 1 : 1;
    if (opens > 20) return emptyResponse(429);
    const window = recent ? prior.window : now;
    if (previous) {
      const state = previous.deserializeAttachment() as Connection;
      if (now - state.lastFrame < staleAfter) {
        // Consume even a conflicting proof. It cannot be replayed later
        // to claim the slot immediately after its original owner leaves.
        kv.put<Admission>(side, { issued, until: state.until, opens, window });
        return emptyResponse(409);
      }
      previous.close(1001);
    }
    const until = now + maxAge;
    kv.put<Admission>(side, { issued, until, opens, window });

    const sockets = new WebSocketPair();
    const server = sockets[1];
    server.binaryType = "arraybuffer";
    this.ctx.acceptWebSocket(server, [side]);
    server.serializeAttachment({
      side, until, lastFrame: now, window: now, frames: 0, bytes: 0,
    } satisfies Connection);
    try {
      await this.scheduleCleanup();
    } catch {
      server.close(1011);
      return emptyResponse(503);
    }
    return new Response(null, { status: 101, webSocket: sockets[0] });
  }

  webSocketMessage(ws: WebSocket, message: string | ArrayBuffer): void {
    const state = ws.deserializeAttachment() as Connection | null;
    if (!state || ws.readyState !== WebSocket.OPEN || Date.now() >= state.until) {
      ws.close(1008);
      return;
    }
    if (!(message instanceof ArrayBuffer) || !message.byteLength ||
        message.byteLength > maxFrame) {
      ws.close(1008);
      return;
    }
    const type = new Uint8Array(message)[0];
    // Only the phone sends an enrollment proof. Other frames are sealed
    // state, intent or terminal traffic. Don't decode or queue the payload.
    if (type === 0 ? state.side !== "phone" || message.byteLength < 2 || message.byteLength > 1024
                   : (type !== 1 && type !== 2) || message.byteLength < 29) {
      ws.close(1008);
      return;
    }
    const now = Date.now();
    if (now - state.window >= 1000) {
      state.window = now;
      state.frames = state.bytes = 0;
    }
    state.frames++;
    state.lastFrame = now;
    state.bytes += message.byteLength;
    // The terminal can emit 32 base64-encoded 12 KiB blocks per second,
    // interleaved with sealed snapshots, acknowledgements and pulses.
    if (state.frames > 64 || state.bytes > 1024 * 1024) {
      ws.close(1008);
      return;
    }
    ws.serializeAttachment(state);
    const peer = this.current(state.side === "mac" ? "phone" : "mac");
    if (peer) {
      try {
        peer.send(message);
      } catch {
        peer.close(1011);
      }
    }
  }

  webSocketClose(ws: WebSocket): void {
    // Finish both halves of hibernatable connections without echoing
    // untrusted close reasons or reserved status codes.
    if (ws.readyState !== WebSocket.CLOSED) ws.close(1000);
  }

  webSocketError(ws: WebSocket): void {
    if (ws.readyState !== WebSocket.CLOSED) ws.close(1011);
  }

  private async scheduleCleanup(): Promise<void> {
    let next = Infinity;
    for (const [, value] of this.ctx.storage.kv.list<Admission>()) {
      next = Math.min(next, value.until);
    }
    if (Number.isFinite(next)) await this.ctx.storage.setAlarm(next);
  }

  async alarm(): Promise<void> {
    const now = Date.now();
    for (const side of ["mac", "phone"] as const) {
      const slot = this.ctx.storage.kv.get<Admission>(side);
      if (slot && slot.until <= now) {
        this.current(side)?.close(1001);
        this.ctx.storage.kv.delete(side);
      }
    }
    await this.scheduleCleanup();
  }
}
