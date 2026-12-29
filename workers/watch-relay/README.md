# Serlink AI Watch relay for Cloudflare Workers

[中文部署指南](README.zh-CN.md)

This optional Worker connects one Mac and one iPhone per room over WSS. The Mac still talks to the SSH server. You do not need to expose SSH, MCP or a port on the Mac. You can run the relay without iCloud. Approval notifications on a suspended iPhone are a separate, optional Apple service.

For the built-in option choose **Serlink relay** on the Mac and check `wss://relay.serlink.alkinum.com` on iPhone. You do not need a Cloudflare account or relay key. The following instructions are for a separate, private deployment. The default `wrangler.jsonc` has no ticket issuance endpoint. The operator's [hosted configuration](HOSTED.md) is a separate entry point.

## Deploy your own instance

Use a Cloudflare account with Workers and SQLite-backed Durable Objects, Node.js 24 LTS or newer, and the pnpm version pinned in `package.json`. Run the following in `workers/watch-relay` in the repository, or in the extracted folder containing `wrangler.jsonc`.

```sh
pnpm install --frozen-lockfile
pnpm test
```

The tests type-check, run a Wrangler dry run, and exercise an isolated local Workers runtime. They require no account or production key.

1. Choose a unique Worker name in `wrangler.jsonc`. Check the account and name carefully, especially if your account already has a Worker called `serlink-watch-relay`. Use an unused rate-limit namespace ID if another service shares this one. Each service needs its own secret.
2. Generate **32 random bytes** and save them as a **43-character unpadded base64url** value in a password manager. Do not use the Cloudflare API token, an SSH credential, a vault password or a human-chosen password. For a local Mac with clipboard sharing and clipboard history disabled, the following optional command copies a freshly generated value without printing it to the terminal. Save it securely and clear the clipboard after use.

   ```sh
   node -e 'process.stdout.write(require("node:crypto").randomBytes(32).toString("base64url"))' | pbcopy
   ```

3. Sign in to your own account, then paste that value **only at Wrangler's secret prompt**. When creating a new service, allow Wrangler to create the named Worker. The secret command deploys a version immediately. Run the deploy script afterwards to publish the relay and create the Durable Object binding.

   ```sh
   pnpm exec wrangler login
   pnpm exec wrangler secret put SERLINK_RELAY_KEY
   pnpm run deploy
   ```

   Cloudflare also supports [uploading secrets with the first deployment](https://developers.cloudflare.com/workers/configuration/secrets/) from a protected secrets file outside the checkout. Never put the key in `vars`, Git, a command argument, a URL, screenshots or logs. The deployment requires the secret binding. The code rejects requests if its value is absent or malformed.
4. Copy the HTTPS origin reported by Wrangler, for example `https://serlink-watch-relay.example.workers.dev`. You may use a dedicated [custom domain](https://developers.cloudflare.com/workers/configuration/routing/custom-domains/) with a valid certificate instead. Disable `workers_dev` if only your custom domain should be reachable. Avoid redirects, access pages requiring browser cookies, or logging rules that capture headers and paths. Keep WebSocket upgrades enabled.

Review [Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/) and set usage alerts in your own account. An internet-facing endpoint can still incur requests from strangers.

## Pair and check

1. Update both Serlink apps. On the direct-distribution Mac, open **Settings → AI Watch → Change → Self-hosted Cloudflare Worker**. Paste the HTTPS or WSS origin without a path, query or credentials. Enter the same relay secret on this Mac. Serlink uses the key to issue two tickets and does not save the operator key.
2. If both devices use the same iCloud account and you want background approval alerts, turn on **Send approval alerts via iCloud** before pairing. This is off by default. Vault sync can remain off.
3. Choose **Verify and show QR code**. Serlink checks the TLS connection and the Mac's signed handshake before displaying a code. On iPhone, scan directly from the Mac, confirm the domain, authenticate and compare all eight digits on both devices. Cancel on any mismatch. Keep the code private.
4. On iPhone, use **Enable notifications** in the paired view if you selected alerts. Choose **Check notification settings** on iPhone, lock its screen and use **Send test notification** on the Mac. A successful write does not confirm delivery. A notification opens the approvals view. Confirm the current request and authenticate in the app. Keep the view open for live status and interactive terminal use.
5. Test with a short [watch](https://github.com/backrunner/Serlink/blob/main/docs/watch.md) and a harmless command. Deny one request. Close the phone view, open it again and check the latest state. If alerts are enabled, check an actual background notification on the signed devices. A notification may arrive late or never arrive. A missed notification never grants permission.

With or without notifications, tap the bell on **Hosts** or **Settings** on iPhone and authenticate. The **Approvals** view asks the online Mac for the current request and up to eight recent results. Expired requests cannot be approved. **Refresh** checks again without resending a decision. Use **Overview** for tasks and takeover.

**Changing servers or keys.** End active watches, revoke the pairing on the Mac and remove it on the phone. Rotate the secret using `pnpm exec wrangler secret put SERLINK_RELAY_KEY`, then pair again. A key change rejects old handshakes. Do not rely on it to terminate an already accepted socket or revoke device authorization. If you lose a phone, stop and revoke on the Mac first. Changing the origin or enabling the alert channel after pairing also requires a new pairing.

**Troubleshooting.** Check the selected account, the exact HTTPS origin and the 43-character key. Synchronize both device clocks. The local Dart relay speaks v1 and uses **Other WSS relay (v1)**. This Worker accepts only v2. If a mobile network change left a stale connection, allow about 35 seconds without traffic for a fresh signed reconnect. Repeated attempts may be throttled for a minute. If alerts are missing, check iOS notification settings, the shared iCloud account and CloudKit access on both devices. The relay does not hold APNs signing keys or device tokens.

## Security and data flow

- Each upgrade uses `GET /watch/v2/<room>/<mac|phone>` over TLS. The Authorization header carries a short-lived HMAC proof bound to the origin, random room, role, millisecond timestamp and random nonce. The Worker verifies it with Web Crypto before allocating a room. It rejects browser origins, query strings, cookies, subprotocols and v1 bearer credentials. It forwards a fresh internal request without the incoming authorization header.
- Each device stores its own role ticket in the existing local pairing record. The QR contains only the phone's ticket, public enrollment material and routing data. The operator can issue tickets, observe metadata, delay, block or replay traffic. A ticket alone cannot decrypt a paired session or sign an approval. The [device protocol](https://github.com/backrunner/Serlink/blob/main/docs/watch.md#pairing-and-data-boundaries) handles end-to-end encryption, independent signing, freshness and one-time decisions.
- The [hibernatable Durable Object](https://developers.cloudflare.com/durable-objects/best-practices/websockets/) forwards binary enrollment, encrypted state and terminal frames only to the opposite role. It never buffers offline traffic or writes messages to storage. SQLite KV retains admission timestamps, counts and expiry per role. WebSocket attachments retain connection timing, role and counters. A scheduled alarm removes expired entries after 25 hours, subject to scheduler delays. Reconnecting renews the relay slot only. It cannot extend a watch grant.
- The edge applies a [per-location rate limit](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) of 60 upgrade attempts per minute per source IP. The room separately allows up to 20 openings per minute per role, one live socket per role, 128 KiB per frame, 64 frames and 1 MiB per second per sender. The timestamp window is 30 seconds. Edge limits are approximate and cannot guarantee availability or a billing cap.
- The Worker does not log requests in application code. Cloudflare and anyone operating the endpoint may still observe IPs, routing IDs, roles, public enrollment fields, timestamps, sizes and traffic patterns. Disable optional request logging, tracing and third-party collectors. Treat URLs in diagnostic logs as sensitive.
- Enabling iCloud alerts on a relay pairing writes a random change signal to an independent private CloudKit record when a review is pending. Disabling notifications on iPhone removes the subscription. To stop the Mac writing signals, pair again with the channel off. No command, host, output, approval decision, relay ticket or Worker key is included in the signal.

## Local verification

```sh
SERLINK_TEST_STALE_SOCKET=1 pnpm test
```

In a full Serlink checkout you can also run the app integration test from the repository root.

```sh
flutter pub get
SERLINK_TEST_WATCH_WORKER=1 flutter test --no-pub test/features/watch/watch_worker_integration_test.dart
```

The first command includes the timed network-replacement test. The second test uses OpenSSL, temporary loopback TLS, both Serlink controllers, the MCP decision flow, a test signer and an in-memory notification provider. It never contacts a user host, Cloudflare account or Apple account.
