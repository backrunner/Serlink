---
title: "AI Watch"
description: "Run tasks on an always-on Mac. Review commands, see results and take control from iPhone."
order: 8
---

## Try your first watch

In builds with **AI Watch**, use the direct macOS distribution for execution and an iPhone with biometrics enabled for control. Keep Serlink open on an awake, connected Mac with power. Sleep, closing the lid, signing out or quitting can interrupt work.

1. On the Mac, unlock the [vault](/docs/vault), connect to the host, verify the host key fingerprint through a trusted source and save it.
2. Open **Settings → AI Watch** on both devices. Use private iCloud with the same Apple account on both. Vault sync can stay off. On a locked iPhone vault, use the control at the top of Hosts.
3. Scan the QR code directly from your Mac within three minutes. Authenticate on iPhone and check all eight digits on both screens before confirming on the Mac. Keep the code and screenshots private.
4. Select **Set up watch** on the Mac. Review the login, fingerprint, duration and scripts. For a first run, choose **On demand** and **Keep this session**. Leave automatic repair and manual commands off.
5. Authenticate on iPhone, activate for 15 minutes and tap **Check now**. Check the target, exit code and output, then repeat after locking the Mac vault. Tap **End watch** when finished.

One phone and one target host can participate at a time. Pairing can persist. Watches last up to 24 hours. Expiry or a Mac app restart requires new authorization on the Mac. The phone cannot unlock the vault, log in to macOS or extend the deadline.

## Choose the permissions

- **Approvals only** forwards eligible command prompts for authorized [MCP](/docs/agents) sessions on the selected host. The connected endpoint, SSH login and host key must match. Existing approval rules still apply. Locking the vault ends this watch. Client access, host trust, file operations and raw terminal input stay on the Mac.
- **On demand** opens a connection on the Mac. Activate it from iPhone for 15 or 30 minutes within the original deadline.
- **Scheduled checks** runs a check immediately and repeats at your interval. The default reports uptime and root disk space. It tests command success and has no disk usage threshold.

**Keep this session** lets an existing connection survive vault lock. If it drops, set up again on the Mac. For reconnection, configure a separate, restricted server account and key. The Mac retains that key in memory for this watch and can reconnect directly.

Choose repeatable, read-only checks without secrets. Return 0 for healthy or 1 for a fault. After two consecutive exits of 1, Serlink checks again before repair. Repairs need approval by default. With explicit permission on the Mac, a fixed script can run automatically once per watch. A successful repair is followed by another check.

## Send a task and review it

On the Mac, choose **On demand** or **Scheduled checks**, then turn on **Accept tasks with Codex**. Select a trusted, signed-in Codex CLI. From iPhone, send a task such as “Check free space on the log volume. Diagnose only.” Codex receives the task, counts and previous exit code. Optional excerpts can contain sensitive data. Model charges may apply. See [privacy](/privacy).

Each suggestion can include one command. Check the target, execution context, entire command and time remaining before denying or allowing once. Server output and suggestions can mislead you. Each action requires biometric confirmation on iPhone. For private iCloud, choose **Enable notifications** in the paired view. Notifications can be late. An expired request cannot authorize work.

## Take control or end access

**Take control** interrupts automation, withdraws pending decisions and pauses MCP access to that host. The Mac must enable manual commands before the phone can submit them individually. A live terminal also requires a self-hosted WSS relay, separate authorization and an active foreground connection. It lasts up to five minutes and is unavailable with model command protection enabled.

If the Mac cannot save the pause, it still blocks the host for this session. Check Keychain access and select **Retry** on the Mac before restarting.

**End watch** closes the watch connection. Work already submitted may continue remotely. Check the server before retrying an unknown result. Resume paused MCP access separately on the Mac.

When the Mac starts processing a local or remote vault reset, it ends the current watch. Even if the reset fails, you need to set up a new watch on the Mac.

If the phone is lost, remove the pairing on the Mac. An online phone can also choose **Unpair both devices** and wait for confirmation. Removing the pairing only on iPhone leaves the Mac authorization in place.
