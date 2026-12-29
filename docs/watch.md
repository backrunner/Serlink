# AI Watch

Run one time-limited SSH watch on a direct-distribution Mac and control it from one paired iPhone. Both builds need the feature. The Mac App Store build, demo, Windows and Linux do not host watches. Installing a build does not start a watch or enable a model.

## First run

1. Keep the Mac signed in, powered, connected and running Serlink. Allow the Mac to stay awake. Serlink requests an activity assertion during the watch. Closing a laptop, sleep, logout or quitting can still interrupt it.
2. Unlock the Mac vault. Connect to a test host, verify its key fingerprint independently and save it. Use a restricted account whose server-side permissions match your task. Keep the Mac and phone clocks accurate.
3. Open **Settings → AI Watch** on both devices. On iPhone the bell on Hosts or Settings opens the approvals view even when the phone vault is locked. For a new pairing the Mac selects **Serlink relay**. Choose **Verify and show QR code** and verify `wss://relay.serlink.alkinum.com` on the phone. You can also use your own relay or choose **Private iCloud** with the same Apple account and CloudKit environment on both devices. Vault sync can stay off.
4. Scan the Mac display directly within three minutes. Authenticate on iPhone, compare **all eight digits** on both devices, then confirm on the unlocked Mac. Cancel on a mismatch. Keep invitations and screenshots private. Only confirm when the phone shows the matching digits.
5. Choose **Set up watch** on the Mac, select the verified host, **On demand**, a one-hour deadline and **Keep this session**. Start with manual commands, repairs, model access and MCP forwarding off. Review the SSH login, destination, fingerprint, script and deadline on the final screen.
6. Open the paired view on iPhone, activate for 15 minutes and choose **Check now**. Verify the exit status and output. Lock the Mac vault and repeat. Only the explicitly authorized connection remains available to this watch. The phone cannot unlock the vault, start a new watch, log in to macOS, change the host or extend the deadline.
7. End the watch. Check that the Mac has closed the watch connection and returned to idle. A later watch needs fresh setup on the unlocked Mac. The pairing can remain in place.

The guide for operators is available in [English](../website/content/docs/en/watch.md), [简体中文](../website/content/docs/zh/watch.md) and [日本語](../website/content/docs/ja/watch.md).

## Permissions and execution

| Mode | Available on iPhone | Mac vault lock |
| --- | --- | --- |
| Approvals only | Review one eligible command from an authorized, connected MCP session | Ends this watch |
| On demand | Activate for 15 or 30 minutes within the original deadline, check now, send a task if enabled | Retains the scoped SSH connection |
| Scheduled checks | Run now and every 5, 15, 30 or 60 minutes, with optional recovery and diagnosis | Continues within the original deadline |

The maximum grant is 24 hours. Startup restores a pairing and any MCP pauses, never an execution grant, pending approval, SSH key in use or job. The Mac checks both the wall clock and elapsed time, cancels setup on lock and withdraws approvals when their scope changes. Changing a relevant saved record ends the watch. A major clock change, corrupted record or expired request can require setup again.

**Keep this session** opens a separate SSH transport during setup. It excludes workspace startup commands, default forwarding and agent borrowing. Authentication buffers are released after setup. Existing shell and transfer sessions have their own lifetime. If the retained transport is lost, set up again on the Mac.

**Separate key** permits reconnection before a new operation. Choose a different, non-root SSH login and a separate private-key identity for a direct connection. Restrict that login and key on the server. Serlink checks identity references and available public fingerprints but cannot establish whether two accounts have equivalent privileges or two imported files contain the same key. It retains the selected authentication material in the Mac process until the watch ends, including while the vault is locked. Reconnection checks the pinned host key. It never retries a submitted script. Treat memory on the running Mac as sensitive.

**MCP approvals** require the existing [local client authorization](mcp_agent.md), a connected session, a matching SSH login, endpoint and verified server key. Changing transports, grants, input state or policy can cancel a prior approval before submission. Normal local approvals keep their existing rules. An existing session or task allowance can still cover ordinary commands without a prompt. Review the client permissions and command approval settings separately. Remote approval can only allow once or deny the active command. Host trust, client permissions, transfers, raw input and disconnect-risk prompts remain on the Mac. An interactive shell can have a different effective user and working directory from its SSH login.

### Checks and recovery

The built-in check runs `uptime && df -Pk /`. Exit zero means the command succeeded. To monitor a specific fault, create a reviewed snippet that exits 0 when healthy and 1 for the fault. Keep checks repeatable and free of side effects. For example, if an existing service publishes a readiness file, a simple check is shown below. Verify that the SSH account can access the directory and that a missing file really indicates a service fault before enabling any repair.

```sh
test -f /srv/example/ready
```

The Mac counts only consecutive exits of 1. After two, it can offer one reviewed repair script and checks again before submitting it. A healthy result skips the repair. A successful repair is followed by a verification check. Automatic repair is off by default and can run at most once per watch. Enable it only for a fixed, tested, safe-to-repeat action. A policy classification does not prove a script is harmless. Snippets requiring confirmation are ineligible for automation. Each script uses a new `sh -s` channel with a two-minute timeout. Missing exit status, interruption after submission or lost transport can leave the result unknown. Inspect the server before retrying.

### Optional Codex proposals

Select **On demand** or **Scheduled checks**. Turn on **Accept tasks with Codex** in the next step. Choose a trusted, signed-in native Codex CLI on the Mac. Serlink resolves supported npm launchers to their native executable, checks the selected file at setup and again before use, and stops the subprocess on cancellation or timeout. It relies on a trusted local installation and OS account. An incompatible CLI or changed executable can require setup again.

Serlink invokes `codex exec` with a private working directory, structured output, restricted environment, disabled execution tools, no configured MCP servers and no user rules, memories or skills. A zero [project instruction limit](https://learn.chatgpt.com/docs/agent-configuration/agents-md) disables project files. Global instructions have a separate loader in the [Codex app server](https://github.com/openai/codex/blob/rust-v0.180.0/codex-rs/app-server/src/message_processor.rs). The Mac runs the CLI through `/usr/bin/sandbox-exec` with reads of `AGENTS.md` and `AGENTS.override.md` denied. If the sandbox cannot start, the proposal fails without an unrestricted retry. Serlink writes the task to stdin. The model gets the task, check counts and previous exit status. If you explicitly opt in, a filtered excerpt of up to 1,800 characters may be sent. Filtering can miss credentials. Do not put secrets in tasks, scripts or output. The CLI can use its own login and service, with associated usage charges and data handling. The separate command decision model can also receive complete scripts when enabled.

Each interaction yields a summary and at most one proposed script. Treat server output and suggestions as untrusted. Verify every line and the login before allowing it. A model proposal always needs its own approval. Optional automatic diagnosis runs once after repeated failures and has the same restriction.

### Takeover, stop and revocation

- **Take control** withdraws outstanding reviews, interrupts the current work and pauses MCP on the selected host. It releases agent handles and requests cancellation of jobs and transfers. Borrowed workspace tabs may remain open. The Mac saves the pause by vault and host ID until explicitly resumed on an unlocked Mac, even across unpairing. If the Mac reports that it could not save a pause, the current session still blocks the host. Check Keychain access and choose **Retry** on the Mac before restarting.
- Manual commands require a separate setup choice. The phone shows the full script before signing. Taking control from standby can activate a 15-minute manual window if allowed. Taking over an active window never extends it.
- An interactive terminal requires separate opt-in, the live relay, takeover and a fresh biometric authorization. It is unavailable with command model protection enabled. A full PTY sends keystrokes directly without per-command review. It closes on exit, excessive delay, socket replacement, backgrounding or after five minutes at most. Never leave it open unattended.
- **End watch** stops further watch work and closes its transport. It leaves independently authorized MCP access in place. Commands already submitted through any channel may continue on the host. An acknowledgement means the Mac received the action. Check the activity and exit status for the outcome. A missing response can still mean the action reached the host.
- The Mac ends the watch before processing a local or remote vault reset. It closes the retained connection and blocks new enrollment during cleanup. If the reset fails, the watch stays off until you set it up again on the Mac.
- To revoke a lost phone, remove the pairing on the Mac. An online phone can request **Unpair both devices**. Wait for its receipt. A local-only removal or lost response does not verify Mac revocation. Use the Mac to check. If a device or SSH key may be compromised, revoke access at the server as well.

## Pairing and data boundaries

The QR contains a short-lived Mac X25519 public key, random room and routing information. The phone signs the enrollment transcript with its per-pair P-256 key. The Mac verifies it before showing the comparison code. Both sides derive a shared key and comparison value from the exchange and transcript. Manual comparison authenticates the chosen phone. The Mac verifies possession of the paired key without attesting the phone's hardware.

The iOS implementation uses a biometric-protected [Secure Enclave key](https://developer.apple.com/documentation/security/protecting-keys-with-the-secure-enclave) and a device-local Keychain item tied to the current biometric set. Backgrounding or closing the view discards the unlocked control link. Biometric changes can require pairing again. The Mac keeps the pairing outside the vault in the device-local Keychain, bound to the local vault identity. The app uses AES-GCM with room and direction context. Every action signs its purpose, room, authorization epoch, request ID, timestamp, previous receipt ID, action and arguments. The Mac checks the previous receipt so a delayed command cannot follow a newer accepted one. Takeover, stop and unpair may supersede a missing receipt. They still require a valid signature and current authorization epoch. Approval arguments identify the exact review and digest. The Mac rejects expired, duplicate or invalid requests and resets the epoch when permissions change. The phone requires a fresh challenge response before acting. A signed request is valid for up to 60 seconds, subject to the shorter review or grant deadline and clock tolerance.

Messages can contain commands, login details, results and private operational data. The transports do not need SSH credentials. Each provider can observe routing metadata, times, sizes and availability. A compromised endpoint or malicious local CLI is outside the protection of the transport. Pairing does not guarantee delivery. The Mac keeps up to 24 metadata-only receipts in device-local storage per pairing, reserving room for the eight most recent approval results. The Mac checks that pending execution records were saved before dispatch. Pending records from a prior process are shown as unknown. The phone never automatically resends an uncertain action. The latest output is capped at 4,096 bytes. Unpairing requests deletion of receipts, CloudKit records and subscriptions. Offline cleanup can leave encrypted records behind.

### Serlink relay

New Mac pairings default to the Serlink-operated Cloudflare Worker at `wss://relay.serlink.alkinum.com`. Existing pairings keep their current route. To switch, end the watch, unpair and pair again. Simply opening the setup screen does not contact the service. The relay supports live terminal traffic and approval checks without an iCloud account. Turn on **Send approval alerts via iCloud** before pairing if you also want background reminders.

When you request a QR code the Mac sends an empty HTTPS POST to `/watch/v2/rooms` with `X-Serlink-Enroll: 2`. The service chooses a random 24-byte room and issues two scoped transport tickets. Callers cannot request tickets for a named room. The Mac will not follow redirects, accept a new origin from the response or show a QR before the WSS connection succeeds. The QR contains only the phone's ticket and public pairing and routing information. Pairing keys are generated locally. Verify the relay address and all eight digits on both devices.

The operator can issue transport tickets, see public pairing data, IP addresses, timings and traffic sizes, and interrupt the connection. After pairing, tasks, approvals and terminal traffic are encrypted between devices. A relay ticket cannot approve an action. The Worker forwards live frames without queuing them or writing their contents to storage. See [hosted deployment](../workers/watch-relay/HOSTED.md) for limits and operator checks.

### Private iCloud

Use the existing private `SerlinkSyncObject` records, independent of vault sync. Paths are `watch/<room>/0` for the Mac, `watch/<room>/1` for the phone and `watch/<room>/2` for generic alerts. Initial join data contains public keys and an enrollment signature. The two outboxes then carry encrypted messages. Only a random change signal goes into the alert record. The optional [query subscription](https://developer.apple.com/documentation/cloudkit/ckquerysubscription) uses an alert body containing no host or command. On iPhone, open the paired view and choose **Enable notifications**. Check the [CloudKit release checklist](cloudkit_production_release.md) for production prerequisites. Push delivery can be delayed or disabled. Refresh the foreground view to obtain current status.

### Cloudflare Worker

Deploy the [Worker in your own account](../workers/watch-relay/README.md) and choose **Change → Self-hosted Cloudflare Worker** on the Mac. Use the exact HTTPS or WSS origin and the 32-byte base64url operator secret configured in Wrangler. The app clears the field after submitting and retains only a role-specific ticket per device. A failed TLS connection or rejected Mac handshake prevents displaying the QR. Compare the origin on iPhone before connecting and check all eight digits before confirming on the Mac. Use current apps on both devices.

The Worker accepts only v2, with signed, time-limited upgrade proofs bound to the origin, role and room. It limits connections and frame sizes, routes only to the opposite role and stores timers and counters in a Durable Object. It sees public enrollment data and traffic metadata. The relay has no approvals database, SSH credentials, private signing keys, APNs credentials or message queue. If the phone is offline, it must query the Mac for current state after reconnecting. Secure the Cloudflare account and avoid request logging. Revoking on the Mac is the authority for stopping device access.

### Find an approval without a notification

Tap the bell on **Hosts** or **Settings**, or open **Settings → AI Watch → Approvals**. Authenticate on the paired iPhone. The phone queries the Mac over the paired connection even if alerts are off or unavailable. On private iCloud the Mac polls more often while a request is pending. A Worker pairing can still fetch the request without iCloud. The phone displays a waiting state until the Mac replies. **Refresh** asks for a fresh reply without replaying a decision. Use **Overview** to return to tasks and takeover.

A pending request can be decided only before its deadline. Recent decisions show up to eight approval results for this pairing, including declined, withdrawn and expired requests. A decision is separate from execution. These receipts contain no command, output, host or account and cannot be used to resubmit a job. Both the live request and history disappear from the phone when the watch view locks. Keep the Mac online to check again. Older builds may have incomplete history.

### Approval notifications

After enabling notifications, use **Check notification settings** on the iPhone to verify permission and the subscription. Lock the iPhone and choose **Send test notification** on the unlocked Mac. This writes the same generic random signal, with no approval request. It is available once a minute while no review is open. Success confirms an iCloud write only. Check the iPhone for delivery.

A review with at least 45 seconds available can trigger one more generic signal when 10 to 30 seconds remain if the phone has not been in recent contact. The Mac checks that the same request is still pending. This never extends the deadline.

On all WSS transports, **Send approval alerts via iCloud** is optional and defaults to off. Turn it on before pairing to use a second, independent random room. On a new pending approval the Mac writes only a random signal at `watch/<alert-room>/2` in private CloudKit. No encrypted watch outboxes are created for this route. Alerts run independently of the relay connection and do not delay decisions. A failed iCloud write or a delay of at least 12 seconds shows a warning on the Mac and in the next encrypted status for a subscribed iPhone. It clears after a successful signal write. The app cannot verify actual push delivery. Without the optional channel, the relay itself gives no background notifications. Keep the phone view in the foreground.

With the same iCloud account on both devices, open the paired iPhone view and choose **Enable notifications**. Grant notification access when asked. The app checks both the exact subscription and system permission. If disabled, use **System settings**. Turning notifications off removes the subscription. To stop the Mac writing relay signals, end the watch and pair again with alerts off. Private iCloud can also signal other watch updates. The alert text contains no private task details. A tap opens the approvals view, including on a cold launch. It cannot approve, sign, unlock or run anything. Fetch current state and authenticate before deciding. [CloudKit can coalesce notifications](https://developer.apple.com/documentation/cloudkit/ckquerynotification), so never depend on a push arriving before the existing deadline.

### Other WSS relay (v1)

Keep this option for the existing Dart relay. The two devices share a room ticket with this protocol. Build from the repository root with the project SDK.

```sh
flutter pub get
dart compile exe cli/serlink_watch_relay.dart -o build/serlink-watch-relay
```

Generate 32 random bytes in a trusted secret manager and encode them as unpadded base64url. Provide the same value to the service as `SERLINK_RELAY_KEY` and to the Mac pairing form. Keep it out of URLs, source control, logs and command arguments. Start `build/serlink-watch-relay` with the environment injected by the service manager. It binds only to IPv4 loopback, default port 8789, configurable with `PORT`. The QR carries a per-room ticket. Rotating the service key requires pairing again.

Expose the relay through a TLS reverse proxy with a trusted certificate and WebSocket upgrades. The following [NGINX WebSocket location](https://nginx.org/en/docs/http/websocket.html) assumes a dedicated TLS virtual host, a local relay and no redirect. Keep request paths and authorization headers out of upstream logs and tracing too.

```nginx
location ^~ /watch/v1/ {
    access_log off;
    proxy_pass http://127.0.0.1:8789;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Authorization $http_authorization;
    proxy_read_timeout 75s;
    proxy_send_timeout 75s;
}
```

Enter only an origin such as `wss://watch.example.org`, with an optional port. Keep the Mac MCP endpoint private. The relay has no persistent queue, device directory or push service. Use one instance per room and keep the phone view open for live updates. The optional iCloud alert channel above also works with this relay. The relay limits concurrent sockets, binary frame size and traffic per socket. Apply connection limits at the proxy. An operator with a room ticket can disrupt availability. They cannot authorize a command with the ticket alone.

## Verification

Run `flutter analyze --no-pub` and `flutter test --no-pub`. On macOS, `./tool/test_macos_watch.sh` checks the native QR encoder and CryptoKit signature formats with ephemeral software keys. The tests in `test/features/watch` cover protocol and transport behavior, policy, simulated storage failures and the localized UI. For real loopback SSH, start the [disposable fixture](../test/fixtures/ssh/README.md) with `--command-jobs`, then pass its path as `SERLINK_SSH_FIXTURE`. For the optional offline CLI contract test, set `SERLINK_TEST_CODEX_BIN` to a trusted native Codex binary on macOS. Set `SIMULATOR_ID` to your iOS simulator identifier. The CLI test uses a temporary home, a loopback model fixture and a network sandbox.

```sh
flutter test --no-pub test/features/watch \
  test/features/mcp/agent_session_bridge_test.dart \
  test/features/ssh/data/ssh_terminal_integration_test.dart
flutter test --no-pub integration_test/macos_watch_test.dart -d macos
flutter test --no-pub integration_test/ios_watch_test.dart -d "$SIMULATOR_ID"
```

For local Cloudflare tests, run the [Worker verification steps](../workers/watch-relay/README.md#local-verification). Run native iOS and macOS integration targets sequentially so Flutter uses the correct generated test entry point for each platform.

The optional SSH fixture also runs the two controllers through a local TLS relay, a simulated approval signer and a test adviser. It checks command output and exit status after locking the vault, PTY input, takeover, stop and remote revocation. It uses disposable test identities. No external model or user host is required.

### Signed device checklist

Use a dedicated test account and non-production SSH host. Simulator UI and unsigned builds do not validate the following.

1. Pair production-equivalent signed Mac and iPhone builds using the same CloudKit environment with vault sync off. Test mismatched codes, rejected biometrics, camera denial, expiration, cancellation and a new biometric enrollment.
2. Lock both vaults. Verify on-demand activation still requires fresh iPhone biometrics and cannot unlock either vault. Reopen the app from the switcher and check the privacy cover. Reject stale desktop prompts after changing credentials or disconnecting SSH.
3. Enable generic notifications. Test background delivery over cellular on private iCloud and a Worker pairing with iCloud alerts. Test a cold launch, a warm tap, a denied permission, a muted subscription and a late notification. Confirm that the latest state is fetched before a decision, the lock screen reveals no command or host and no vault sync starts. Repeat without iCloud alerts and check that the relay still works in the foreground. Test the Mac notification button against an actual locked iPhone. Miss an approval, reconnect with the bell and verify that an expired result has no action. Confirm a second pending request can be decided once.
4. Test a normal command and a denied command. Race desktop and phone answers. Reconnect the MCP session before submission and verify the old approval cannot run. Confirm one submission and inspect the final exit status.
5. Disconnect the test network before and after a write. Check the unknown result, no automatic replay, no reuse of a closed PTY and the deadline after Mac sleep. Restart Serlink and verify there is no restored execution grant.
6. Take control and restart the Mac app. Confirm the host stays paused until explicitly resumed. Revoke from each end independently and confirm an old phone cannot reconnect. Verify the relay separately if used.
