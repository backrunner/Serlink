# Operating the Serlink relay

This is the Serlink-operated service at `relay.serlink.alkinum.com`. For a private deployment follow the [self-hosting guide](README.md). The default `wrangler.jsonc` uses `src/worker.ts` and accepts authenticated WebSocket upgrades only. Keep it separate from `wrangler.official.jsonc`, which uses `src/official.ts`, a separate Worker, a separate Durable Object namespace and dedicated rate limits.

## Service contract

- `GET https://relay.serlink.alkinum.com/healthz` returns an empty 204 when the signing key is configured and usable. This does not test a WebSocket connection.
- `POST https://relay.serlink.alkinum.com/watch/v2/rooms` accepts an empty request with `X-Serlink-Enroll: 2`. No caller-selected room, request body, origin, cookie, redirect or user account is part of enrollment. A 201 response carries version 2, a fresh random 24-byte room and separate 32-byte Mac and phone tickets, encoded as unpadded base64url. Treat the response as sensitive. Never log it or cache it.
- The Mac sends only the phone ticket in the QR code. The devices use the [v2 WebSocket protocol](README.md) and verify their pairing independently. A ticket grants access to a transport role and cannot sign an approval. Room creation is stateless. The edge verifies the upgrade before allocating a room.
- The hosted Worker can see IP addresses, room and role, public pairing material, times and message sizes. It forwards live frames and does not persist payloads. Admission times, counters and expiry per role are cleaned up about 25 hours after connection, subject to alarm delays. Reconnecting can renew this slot. The tickets themselves remain usable across reconnects. End a watch and revoke a pairing on the Mac to remove authorization. A ticket rotation cannot revoke an execution grant.
- The service has no APNs key or client push tokens. Optional approval alerts use a separate private iCloud record and subscription. The relay does not deliver push notifications.

## Deployment

Use the pinned pnpm version in this directory. Confirm the target account and ownership of the exact [custom domain](https://developers.cloudflare.com/workers/configuration/routing/custom-domains/). Keep workers.dev, preview URLs, request logging, traces and tail consumers disabled. Avoid cache rules on this hostname. No application code should receive the signing root.

```sh
pnpm install --frozen-lockfile
SERLINK_TEST_STALE_SOCKET=1 pnpm test
pnpm exec wrangler secret list --config wrangler.official.jsonc
pnpm deploy:official
pnpm exec wrangler deployments list --config wrangler.official.jsonc
curl --fail --silent --show-error --output /dev/null --write-out '%{http_code}\n' https://relay.serlink.alkinum.com/healthz
```

Ordinary updates reuse the existing [Worker secret](https://developers.cloudflare.com/workers/configuration/secrets/) `SERLINK_RELAY_KEY`. On first provisioning only, supply 32 random bytes encoded as unpadded base64url through a protected secrets file or the Wrangler secret prompt. Keep it out of arguments, source, app bundles and deployment logs. Rotating it invalidates existing tickets and changes room routing. Coordinate rotation with users and re-pair both devices. Already-open sockets can outlive a configuration change.

To check a deployed version, run the following once from the repository root. This opt-in test uses the fixed production origin and normal system TLS. It creates a disposable room with ephemeral keys and exercises pairing, a synthetic terminal data exchange, reconnects, a simulated MCP decision and unpairing. It uses no user hosts, Apple account, physical devices or real commands.

```sh
SERLINK_TEST_OFFICIAL_RELAY=1 flutter test --no-pub test/features/watch/watch_worker_integration_test.dart --plain-name 'official Serlink relay'
```

If a rollout fails, select the previous compatible version of **serlink-watch-official** in Cloudflare's deployment history. Verify the custom domain, key binding, active version and end-to-end flow again. Do not switch the domain to the private Worker or rotate the root to roll back a code change.

## Capacity

Issuance is open to clients that create new random rooms. Per 60 seconds the service requests limits of 6 new rooms per source IP, 120 new rooms per Cloudflare location and 60 upgrade attempts per source IP. A 429 on enrollment should prompt a pause before retrying. The room enforces additional frame, byte and reconnect limits. [Cloudflare rate limiting](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) is approximate and local to a location. These limits do not cap costs. Monitor aggregate Worker and Durable Object requests, active connections, errors, traffic and spend without collecting room paths or authorization data.
