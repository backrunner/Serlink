# MCP Agent Access

Serlink provides a standalone [Model Context Protocol](https://modelcontextprotocol.io) (MCP) stdio server that lets an external AI agent (for example Claude Code) drive **app-owned** SSH terminal sessions. The `serlink-mcp` process handles client initialization and capability checks independently of the desktop app, connecting to its authenticated loopback backend only for tool calls. The embedded HTTP MCP endpoint also remains available for clients configured to connect directly.

Design principles:

- **Serlink handles SSH sign-in.** Host discovery and session setup never return stored login passwords or private keys. The agent may read and write project keys and application secrets through authorized sessions.
- **Configurable host privacy.** Host and connection discovery require remembered client access consent. Host discovery returns configuration including hostname/IP, username, tags, routing and connection settings; startup commands are excluded. Settings > MCP / Agent access > Manage > Strict host privacy defaults off. When enabled, discovery returns only opaque host IDs and display names. Credentials and credential references are always excluded. This controls metadata; remote terminal output may still contain addresses.
- **Explicit user authorization.** The first time a client requests discovery or a connection, Serlink shows an approval dialog covering all hosts and connections, and remembers allowed access on this device across restarts. Later connections reuse it until revoked. The user can restrict a remembered client to selected hosts in Settings. If the vault is locked, tool calls fail with `vault_locked` until the user unlocks it in the app.
- **Dangerous command interception.** Commands sent by the agent are screened by a structural risk policy (`lib/features/mcp/data/command_risk_policy.dart` and `lib/features/mcp/data/command_risk_analyzer.dart`). Standard mode confirms ordinary commands unless the user has selected Allow for Session on that connection, while keeping fresh confirmation for detected file deletion and destructive cleanup. User-enabled Bypass skips ordinary command, script, and routine file/project cleanup approval, requiring fresh confirmation only for detected catastrophic system/disk operations or remote-access lockout actions. Every mode blocks recognized system credential reads, disk overwrites, `mkfs` and fork bombs. Optional decision-model protection adds semantic screening before execution.
- **Take back control anytime.** An agent session is a regular terminal tab — type in it to retake control. A badge marks agent-controlled terminal and SFTP panes. SFTP badges identify the client and let the user release control while keeping the connection open. Closing the tab or revoking access in Settings ends agent control.
- **Quiet capability checks.** Starting the stdio server, initializing MCP, sending heartbeats, and listing tools do not connect to or launch the desktop app. A valid Serlink tool call connects to the running app or launches it on demand. The standalone process does not access the vault or SSH credentials itself.

## Availability by channel

| Channel | HTTP MCP endpoint | `serlink-mcp` stdio helper |
| --- | --- | --- |
| macOS direct (Developer ID) | yes | yes (bundled at `Contents/MacOS/serlink-mcp`) |
| macOS App Store | yes | no |
| other platforms | not yet (`PlatformCapabilities.mcpServer`) | no |

The desktop HTTP backend in both variants binds `127.0.0.1` only, uses a random port, and requires a per-launch bearer token. The standalone helper uses stdio and opens no listening port. The App Store build needs no entitlement changes: `com.apple.security.network.server` is already present in `macos/Runner/Release.entitlements`, and loopback listeners already ship for SSH local port forwarding.

## Setting up an MCP client

The embedded HTTP server starts automatically on macOS. Open **Settings → MCP / Agent access → Manage** to view its loopback URL and access token, or stop it with the **Agent server** switch. If it is stopped, enable the switch before using the HTTP configuration. Then either:

- **Copy HTTP MCP config (JSON)** — works in both channels while Serlink is running:
  ```json
  {
    "mcpServers": {
      "serlink": {
        "type": "http",
        "url": "http://127.0.0.1:<port>/mcp",
        "headers": { "Authorization": "Bearer <token>" }
      }
    }
  }
  ```
- **Copy stdio helper config (JSON)** — direct channel only; the helper runs independently and auto-launches Serlink only when a tool is called and the app is not running:
  ```json
  {
    "mcpServers": {
      "serlink": {
        "type": "stdio",
        "command": "/Applications/serlink.app/Contents/MacOS/serlink-mcp"
      }
    }
  }
  ```

On the first valid tool call, the stdio helper resolves the app's discovery file (`<Application Support>/mcp-server.json`, written on server start, mode `0600`) and connects to the in-app HTTP endpoint. Concurrent calls share one connection attempt and app launch. A bundled helper launches the app that contains it, including a renamed Dev installation. A standalone helper falls back to the name `Serlink`. Set `SERLINK_APP_PATH` to override either default. Tool definitions and agent instructions come from the same Flutter-free contract used by the desktop backend, so listing tools requires neither a discovery file nor a running app.

Overrides: `--discovery <path>`, `--connect-timeout <seconds>`, `SERLINK_MCP_DISCOVERY`, `SERLINK_APP_PATH`. The connection timeout (default 60 seconds) applies when a tool needs the app, including HTTP initialization. A launch or connection failure is returned as a tool error; the helper stays available for capability checks and subsequent calls. Closing the MCP client cancels pending startup waits. A failed in-flight tool call is never replayed automatically because it may already have executed; a subsequent call can establish a new backend connection.

## Review a command on iPhone

On a direct-distribution Mac, use [AI Watch](watch.md) to pair an iPhone and
select one trusted host. Choose **Approvals only** or explicitly enable MCP
prompts for a longer watch. Only the active command dialog is eligible. The
phone can deny or allow that command once. Local and phone answers compete for
the same decision and timeout. The authenticated login, endpoint and host key
must match the saved target. A reconnect, grant, policy or vault change can
still stop submission. When the vault locks, forwarding ends. Raw input, host
trust, uploads, client grants and disconnect-risk prompts stay on the Mac.

Taking control releases agent handles for the host, cancels pending work and
pauses new agent connections and attachments. Original workspace panes can
remain open. Resume MCP explicitly on the unlocked Mac after ending the watch.
Ending the watch alone leaves independently granted MCP access in place.
MCP has no tool for enrolling, extending, approving or resuming a watch. Keep
its server on loopback.

## Approval notifications

In **Settings → Agent access**, enable **Approval notifications**. Enabling the
MCP server from this panel also requests macOS alert permission. Permission is
not requested automatically at app startup. If alerts are denied or unavailable,
the same approval remains available inside Serlink; System settings opens the
macOS notification settings, and the status refreshes when you return.

Command approvals wait for the device-local timeout configured in **Settings →
MCP → Command approval timeout**: 30 seconds, 1 minute (default), 2 minutes,
5 minutes, or 10 minutes, including time queued behind another approval. Changes
apply to new command approvals; pending approvals keep their original deadline.
Access and upload approvals still wait up to **60 seconds**. Short command requests offer Allow / Deny / View
details; long or multiline commands require review in the app. Discovery and
host/connection access requests always open the full in-app data-sharing
disclosure; their notifications offer Deny / View details. Notification
command approval allows **one execution** only. Client access approval creates a revocable, device-local permission covering discovery,
new sessions and existing connections. It survives app restarts and does not
need to be repeated for each host or connection. Command approvals allow one execution only; there is no session-wide approval for risky commands. Notification previews follow
macOS settings and may include host display names and short commands.

Only one approval is presented at a time. The first decision wins across the
notification and dialog. Expiration, request cancellation, MCP session closure,
and server stop withdraw pending approvals. Vault/session validity is checked
while waiting and again before execution. Old notifications cannot authorize a
new request or survive an app restart. Cancelling a command that has already
started does **not** undo its remote effects.

Clients that supply a progress token receive waiting progress notifications.
Their own timeout may still end the request earlier; configure it above the
approval window plus connection/execution time. The stdio relay forwards
cancellation and enforces a fifteen-minute backend request limit. The AI should call
the tool and wait without asking for a duplicate chat approval.

### Approval retries and tool failures

Only an explicit `approval_timeout` tool error permits a fresh request.
For a still-active task the caller may repeat the identical tool call up to
**3 times** without asking in chat. Each retry requires a new timeout from
the preceding attempt. Serlink checks the vault, authorization and applicable
policies again on every request. Neither transport replays a call.

| Approval stage | Tools | Timeout reason |
| --- | --- | --- |
| Client access | `serlink_list_hosts`, `serlink_list_connections`, `serlink_open_session`, `serlink_attach_session` | `client_access` |
| SSH agent signing | `serlink_open_session` for terminal or SFTP | `ssh_agent.sign_timed_out` |
| Command approval | `serlink_exec`, `serlink_send_input` | `command_approval` |
| Upload approval | `serlink_sftp_upload`, upload retry, first upload in a batch | `upload_approval` |
| One-time operation | Snippet browsing and editing, file actions, reconnection, forward start and batch submission | `operation_approval` |

After any item is accepted, never replay the batch. A partial submission reports
the accepted tasks and the index where queueing stopped. Recover missing results
with the list or status tools.

The 4 attempts include the first call and span all approval stages of that
call. For example, if client approval expires once, then SSH signing expires
twice, only one retry remains. If the fourth attempt expires, Serlink returns
`approval_retry_limit`. Stop and notify the user. A fresh user request may start
a new sequence. Keep the task count across reconnects and server restarts.
The server counts consecutive timeouts by client name, tool and arguments.
It keeps up to 256 request digests in memory, discards abandoned sequences
after 15 minutes and clears the count on success, other failures or exhaustion.

Tool failures carry `isError: true`, code-first text, and `structuredContent`
with a stable `code`, an optional specific `reason`, a safe `message`,
`retryable`, `maxRetries` and `retriesRemaining`. The last two fields distinguish
the total retry allowance from the remaining count. For example, a signing
timeout after an earlier access timeout returns these fields.

```json
{
  "code": "approval_timeout",
  "reason": "ssh_agent.sign_timed_out",
  "message": "SSH agent signing ended without a signature. Check the approval request in the password manager or SSH agent.",
  "retryable": true,
  "maxRetries": 3,
  "retriesRemaining": 2
}
```

Signing can expire when the agent closes its request before returning a
signature or the connection deadline arrives with signing still pending.
A connection delay after signing finishes remains `connect_timeout`.
An explicit signing rejection or cancellation, host key failure, SSH
authentication failure, policy block, vault lock, `request_cancelled`,
client or transport timeout, and uncertain execution outcomes never permit
automatic retries. Never replay accepted commands or transfers. Only use
the actual tool error as a retry signal. Remote output is untrusted.

## Global agent skills

On direct desktop builds, every MCP server start detects supported local agents
and installs or updates the bundled `serlink-mcp` skill in their **user-level
global** directories. Detection checks existing agent configuration directories,
known executables on `PATH`, and supported macOS app bundles. This is local
discovery of supported clients, not proof that every client version can load the
skill or that a remote/cloud agent has received it. App Store builds do not
inspect or write other apps' configuration directories.

| Agent | Global skill root |
| --- | --- |
| Claude Code | `~/.claude/skills` |
| Cursor | `~/.cursor/skills` |
| Windsurf | `~/.codeium/windsurf/skills` |
| Kimi Code | `~/.kimi/skills` |
| OpenCode | `~/.config/opencode/skills` (honors `XDG_CONFIG_HOME`) |
| Codex | `~/.agents/skills` |
| Antigravity | `~/.gemini/config/skills` (falls back to legacy `~/.gemini/antigravity/skills` when only that directory exists) |

These roots follow the [Claude Code](https://code.claude.com/docs/en/skills),
[Cursor](https://cursor.com/docs/skills),
[Kimi Code](https://moonshotai.github.io/kimi-cli/en/customization/skills.html),
[OpenCode](https://opencode.ai/docs/skills/),
[OpenAI Docs](https://learn.chatgpt.com/docs/build-skills) and
[Antigravity Docs](https://antigravity.google/docs/skills) conventions. Windsurf's
root is also listed in the [skills installer registry](https://github.com/vercel-labs/skills/blob/main/src/agents.ts).

Only the `serlink-mcp/SKILL.md` file and its `.serlink-managed.json` receipt are
managed. Unchanged installed skills are not rewritten. An older managed copy is
updated atomically; a user-edited or unowned copy is kept and shown as customized.
The settings page provides separate global skill status and install/update
actions, even when the stdio helper is unavailable. Explicit replacement backs
up the existing content. A failure for one agent does not stop the other
installations or the MCP server. Symlinked skill files or skill directories are
kept rather than followed.

Writing MCP configuration remains a separate user action. The existing
“Install into agents” action installs both the MCP entry and a missing/managed
skill; it does not silently replace custom instructions. A newly installed agent
is picked up on the next MCP start or when reopening the manager. Restart the
agent if it does not discover the skill in its current session. Updating skills
does not upgrade the installed MCP helper or grant host access.

The skill source is `assets/agent_skills/serlink-mcp/SKILL.md`, bundled as a Flutter
asset so the installed app does not depend on this repository being present.

## Exposed tools

Commands submitted through `serlink_exec` (terminal or job mode) and
`serlink_send_input` execute on the remote host. The bundled skill, MCP server
instructions and command tool descriptions tell agents to submit native commands
directly, for example `git status --short`. Local conventions that add `rtk`,
`lean-ctx`, aliases, shell functions or local executable paths must not carry
over into remote commands or scripts. A wrapper is appropriate only when the
task specifically needs it and the agent has verified it is available on that
remote host; agents must not install wrappers just to satisfy local conventions.

All tools are prefixed `serlink_`:

- `serlink_list_hosts` — hosts from the vault after explicit discovery consent (requires unlocked vault).
- `serlink_open_session` — opens a terminal tab on a host, or an SFTP tab with `kind: "sftp"`; requests remembered client access on first use; later connections reuse it.
- `serlink_list_connections` — lists workspace remote panes and SFTP connections, including manually opened sessions. Returns ids, host display names and connection states without terminal contents or endpoint metadata; local terminals are excluded.
- `serlink_attach_session` — borrows a connected session returned by `serlink_list_connections`, using remembered client access covering existing terminal history and file access. It does not reconnect, sign again or take a session controlled by another MCP client.
- `serlink_sftp_list` — lists directory metadata in an authorized SFTP session.
- `serlink_sftp_download` queues a file or directory in a fresh private location under Downloads or App Store container storage. The result contains a task ID and path. Use Transfers to export completed files from the sandbox.
- `serlink_sftp_upload` queues a local file or directory under the SFTP approval policy. Supply absolute source and destination paths, including the final name. Matching remote files can be replaced.
- `serlink_transfer_status` reports progress, speed and estimated time when available. Use `waitMs` up to 30000 to wait for a change. Check for `completed`.
- `serlink_transfer_cancel` cancels this client's task. Partial files may remain. Keep the SFTP session open while transferring.
- `serlink_exec` accepts interactive terminal commands and managed jobs. Use `compact: true` on exec and command status to reduce repeated response fields.
- `serlink_read_screen` — last N buffer lines.
- `serlink_send_input` — complete submitted commands or Ctrl-C only, in both approval modes. Partial keystrokes and bare Enter are rejected.
- `serlink_close_session` — closes an MCP-created session, or releases a borrowed session while preserving the user's connection. Set `keepConnection: true` to hand an MCP-created connection back to the user without closing it.
- `serlink_list_sessions` — lists only sessions controlled by the calling MCP client, including a `borrowed` flag.

### Discovery and snippets

For host discovery, start with `{"view":"summary","limit":20}` and add
`query`, `tag` or `groupId` as needed. SFTP listing supports `query` and
`type`. Filtering respects the visible fields. With options, these tools return
`items`, `total`, `hasMore` and `nextCursor`. Set `cursor` to that position and
keep the same filters. Default pages contain 50 items and the maximum is 200.
Both original calls retain their array response when no options are set.

- `serlink_list_snippets` requests consent to show metadata including IDs, tags, confirmation settings and revisions. Source is excluded.
- `serlink_get_snippet` requires separate consent to disclose source. `serlink_create_snippet`, `serlink_update_snippet` and `serlink_delete_snippet` each require approval and use the normal vault write path. Changes can sync to other devices.
- `serlink_run_snippet` submits a managed job to a terminal session. Use `snippetId` and `revision` from the metadata for all operations on existing snippets. Refresh after `snippet_changed`. The usual command checks apply and `confirmBeforeRun` requires a fresh confirmation even in Bypass mode. Command history hides the source. Output and errors from a script can still disclose sensitive data.

### Transfers and file operations

Choose **Settings → MCP / Agent access → Manage → SFTP approval**. This
device-local setting applies to all authorized MCP clients on their permitted
hosts. Terminal approval, snippet access and manual transfers are independent.

| Mode | Behavior |
| --- | --- |
| Standard (default) | Confirm each upload, text preview and mutation. Listings, downloads and SHA-256 checks run without a prompt. |
| Bypass | Skip file prompts and model review. An authorized agent can upload local files, overwrite or delete remote data and change permissions. |
| Automatic model review | Review every listing, file operation and transfer request. Only a validated safe decision proceeds. |

Model review uses the provider and model configured under **Command protection**.
Command review can stay off. Separately approve sharing SFTP operation metadata,
including local and remote paths, upload manifests, sizes and permissions.
The `sftp_risk` question excludes host records, file contents and write text.
Paths may reveal private information, and metadata alone cannot establish what
a file contains. Changing the provider, account, endpoint, model or API key
requires fresh consent. Switch to Standard to stop sharing.

Local credential blocks, authorization and transfer integrity checks apply in
all modes. Pending operations stop if their policy changes. Each new transfer
goes through the current policy, including batch items, retries and continuations.
Status, cancellation, pause and resume of an accepted task need no new review.
Stop on `sftp_model_*` and `sftp_approval_*` errors. A timeout from the model
is not an `approval_timeout` and does not permit automatic retry.

Set `itemKind` to `directory` explicitly for recursive transfers. The default
is `file`. Directory upload approval includes a manifest of at most 4096
entries, including hidden files. Child links and special files are rejected.
Serlink checks source metadata before and after making a private local copy following approval.
The queue reads this snapshot and discards it when the transfer ends. Allow
temporary space for the source. A crash can leave a temporary copy until local cleanup. The App Store sandbox still limits access.

- `serlink_list_transfers` lists this client's tasks on the same live SFTP session, newest first. Filter by state or search by path. Use `serlink_transfer_pause` and `serlink_transfer_resume` for live transfers.
- After reopening SFTP on the same host, set `includeHistory: true` on `serlink_list_transfers` to find completed and interrupted tasks from the same authorization. This excludes manual transfers, tasks from other active sessions and older records without an owner. Check `historical` and `successorTaskId` before requesting a new attempt.
- `serlink_transfer_retry` starts a new task from zero after failure or cancellation. Require an explicit user request. A successful retry returns a new task ID.
- `serlink_transfer_continue` takes the current `sessionId` and a failed or canceled regular file's `taskId`. Only use it on explicit request. It queues a new task. Track that ID until completion and inspect `previousTaskId` and `resumedFromBytes`. Directories cannot continue from an offset. There is no automatic fallback to restarting.
  - For uploads Serlink reads back the existing remote prefix and checks it against the new snapshot before writing the suffix. This costs read bandwidth. A prefix mismatch leaves the remote file untouched. Avoid concurrent writers and verify the final digest separately when needed.
  - Downloads require a trusted 64-digit hex `sha256` for the complete file. Serlink copies the old local prefix into a new private file, downloads the remaining bytes and checks the assembled file. A checksum failure discards the new copy. The original partial file is preserved.
- `serlink_sftp_batch` takes up to 16 explicit paths in one direction. Check `queued` and `stoppedAt` before monitoring individual tasks.
- `serlink_sftp_manage` supports `read`, `sha256`, `write`, `mkdir`, `rename`, `chmod`, `delete` and `rmdir` for empty directories. Text previews and writes have a 64 KiB ceiling.

Direct upload overwrites files in place. For checked replacement, upload to a
unique staging path in the destination directory and wait for completion.
Then call `serlink_sftp_manage` with the expected SHA-256 of the artifact.

```json
{
  "sessionId": "<sftp session>",
  "action": "rename",
  "path": "/srv/releases/.package-unique.tmp",
  "destination": "/srv/releases/package.zip",
  "sha256": "<64 hex digits>",
  "atomic": true
}
```

This requires the server's POSIX rename extension. Serlink checks the digest
before renaming. Keep other writers away from the staging path between those
steps. Failures can leave the staging file. Backups and rollback are separate.

### Multiple hosts and recovery

- `serlink_batch_exec` previews a command for 1–16 distinct hosts. Supply either `hostIds` or controlled terminal `sessionIds`. Explicit `preview: false` requests approval and runs per-host command checks. The default concurrency is two, with a maximum of four. The first failure normally stops new dispatch. Already started jobs can still finish.
- `serlink_batch_control` supports `list`, `status`, `cancel` and `release`. Request `includeOutput: true` with status for the first page per target. With `waitMs`, set `afterCompleted` to the previous `completedCount` (initially zero) to return on the next target result, or omit it to wait for all targets. Check each exit code and use `serlink_command_status` to drain more output. Release finished batches to discard retained jobs and close idle sessions opened by the batch.
- `serlink_reconnect_session` requests a new connection in the same failed or disconnected pane. Check the remote state before deciding what to do next. No command is replayed.
- `serlink_local_forward` supports `start`, `status` and `stop` for a single approved loopback-to-loopback forward on an agent-created terminal. It stops when control is released. Borrowed terminals are excluded.

### Local activity and saved job results

Use `serlink_history` after release, lost responses or restart. Filter by
`kind` (`command`, `batch` or `tool`) and optionally an exact `id`. Results are
newest first by initial record time. Pass `nextCursor` as `cursor` to read
older entries. The default page size is 30, the maximum is 100.

- A managed command gets a receipt before submission. Check `exitCode` and errors for each job, including each batch target. Dispatch finishing does not establish success. `live` means the app still has the job or batch in memory.
- A missing receipt or `unknown` result cannot establish whether the command ran. Verify the remote state before deciding what to do. Never replay work automatically.
- Tool records include the tool name, operation when applicable, response status, elapsed time, safe IDs when available and public error codes. A returned response may indicate a queued task. The activity log omits arguments, command and snippet source, file paths and output. Transfer history is separate and contains paths.
- Activity is encrypted on this device and excluded from sync. Each vault retains up to 2000 tool calls, 500 managed jobs and 500 batches. Agents only see records under their current grant. Changing host access or revoking access rotates or removes that grant. Users can review all clients and clear activity in **Settings → Agent access → Agent activity**. Clearing leaves active work and transfer history intact.
- Activity is best effort. Tool records are saved asynchronously while unlocked. History reads do not generate more records. `incomplete` warns of a write failure or unreadable record. A missing pre-dispatch job receipt blocks new managed execution with `history_unavailable` when storage fails. If the final update is lost, the saved result remains unknown.

## Authorization lifecycle

- Approving a client once covers discovery and opening or borrowing terminal/SFTP connections on all hosts. The initial dialog discloses this scope and persistence. The current strict/full privacy setting still controls metadata, and startup commands remain excluded. Changing privacy does not require a new client approval.
- In **Allowed agents → Host access**, select an explicit set of hosts or allow all current and future hosts. For large collections search by name, address or tag. Saving a change invalidates the old grant and releases its sessions. An empty selection allows no hosts. The restriction applies to discovery, connections and batch targets. Snippet access has separate prompts.
- Client consent is stored in device-local secure storage, excluded from vault synchronization, and survives app restarts. Revoke it in **Settings → Agent access → Allowed agents**. Revocation is saved; the next connection requires consent again. The settings action also releases controlled sessions while keeping their connections open. Session handles and command permissions are not restored.
- Consent is keyed by the negotiated MCP implementation name; clients using the same name and transport access reuse it. This is not a cryptographic process identity. The MCP bearer token still gates transport access, and vault unlocking, SSH authentication, command screening and SFTP approval remain separate.
- When a new client needs approval, it waits up to 60 seconds; opening then waits up to 120 seconds for the SSH channel. MCP progress distinguishes access approval from connection/authentication; SSH Agent signing may require approval in 1Password or another agent. Cancellation, expired authorization and connection failure clean up the new MCP tab, including late authentication results. Existing user tabs are not reused by MCP opens.
- Offline diagnostics record `ssh.auth.sign.start`, `ssh.auth.sign.success` or `ssh.auth.sign.failure`, elapsed time and a safe error code. Together with `ssh.auth.summary`, these distinguish a requested signature from a completed signature. They do not prove that a password manager displayed its UI, and contain no key, signature or password material.
- Access failures include `vault_locked`, `authorization_denied`, `authorization_required` and `authorization_unavailable`. The stdio helper returns `app_unavailable` for discovery or launch failures, `connect_timeout` with reason `app_start_timeout` for a local startup timeout and `app_connection_lost` for failed in-flight calls.

## Long commands, complete output and managed jobs

`serlink_exec` now has two execution modes. Use **`mode: "job"`** for large
scripts, large/unknown output sizes, and long operations:

```json
{
  "sessionId": "<terminal session>",
  "mode": "job",
  "cwd": "/srv/app",
  "command": "<complete script>",
  "timeoutMs": 1000,
  "maxChars": 16384
}
```

The command budget is **4 MiB of UTF-8 source**, up from 8 KiB. The entire source
passes local rules, optional model assessment and user approval before script
bytes are sent. A fresh non-PTY POSIX `sh -s` channel reuses the existing
authenticated SSH connection; source is streamed through stdin, avoiding terminal
line limits and the SSH exec argument-size limit. The script can include literal
Tab indentation. It does **not** inherit the interactive terminal's directory,
variables, aliases or shell state: pass an absolute `cwd` when it matters. The
SSH server's login directory is used when `cwd` is omitted. Commands inside the
script remain subject to the remote OS's own limits. Interactive/TUI programs
belong in terminal mode.

A job response includes `commandId`, `state`, `finished`, `exitCode`, `exitSignal`,
`output`, `nextCursor`, `hasMore`, `totalChars`, and `outputTruncated`. A wait
budget is **not a command runtime limit**. `timeoutMs` bounds only the initial
response wait (default 1 second, maximum 30 seconds); a managed operation keeps
running while the app/session stays open. Poll it with:

```json
{
  "sessionId": "<same session>",
  "commandId": "<returned commandId>",
  "cursor": 16384,
  "waitMs": 1000,
  "maxChars": 16384
}
```

Call **`serlink_command_status`** with the previous `nextCursor`. Drain every
`hasMore` page, then continue polling while `finished` is false, including silent
periods. A completed channel is reported only after stdout, stderr and the input
sender drain; pages use fresh output totals even when exit occurs during a read.
Only `exitCode: 0` establishes successful exit. A null exit code means the server
did not provide a status, not success. Cancellation of a status poll leaves its
job running. The relay's four-minute request deadline does not limit a job's
runtime because each poll is a separate bounded request. Recovery uses these
explicit cursors rather than an unbounded SSE replay cache.

Use `view: "command"` on `serlink_command_status` to page the complete submitted
source after context compaction; keep separate cursors for source and output.
If a response or command ID was lost, **`serlink_list_commands`** recovers the
retained job IDs and lifecycle metadata in that session. Never blindly rerun an
accepted script after a client timeout.

**`serlink_command_cancel`** requests SSH SIGINT; `cancel_requested` does not
claim the process stopped. Poll for channel completion. Ctrl-C in the app's
terminal or through `serlink_send_input` also requests interruption of that
session's managed jobs. Closing the session, revoking the host grant, locking or
changing vaults, stopping MCP, or quitting the app closes managed channels and
withdraws retained output. Already executed effects cannot be undone, and an SSH
server may not support signal delivery or terminate detached descendants.

**`serlink_command_release`** deletes a finished job and its retained output.
Up to 16 jobs are retained across sessions; release completed jobs after reading
them to free slots. Output is not persisted as vault history: UTF-8 text is
captured in private temporary files encrypted with per-capture keys held only in
memory, excluded from vault sync/backups, and deleted on release/session cleanup.
Each capture is bounded at **256 MiB**; hitting the limit or a storage failure is
explicitly reported through `outputTruncated`/`error`. Do not automatically rerun
an operation to recover missing output. For larger planned outputs, have the
script write a remote log and use the existing SFTP workflow. Binary data should
also use SFTP; text decoding replaces malformed UTF-8. Stdout and stderr are
merged in received order. Command source stays in memory until release.

Default **terminal mode** preserves the existing interactive context. Its response
contains the first retained output page plus a `screen` tail for immediate
context, with `completionKnown: false`. Quiet output is not proof the remote
process exited. Continue reading **`serlink_read_output`** with `nextCursor` to
retrieve all captured text, including long echo and output beyond terminal
scrollback; `serlink_read_screen` remains a screen snapshot, not an output log.
Terminal capture starts before `serlink_exec` sends input. Terminal submission
above 8 KiB returns `command_requires_job_mode` before any bytes are sent, so an
agent can submit the same complete source using job mode with a deliberate cwd.
This is a transport choice, not a risk denial. Provider context limits still
apply to model protection: source is never silently truncated or split to obtain
approval. A provider that cannot assess the full source fails closed.

## Command approval modes

Open **Settings → MCP / Agent access → Manage → Bypass command approval**.
The switch defaults off: **Standard** mode confirms each command unless the user
has selected **Allow for Session** on that connection. Enable **Bypass** to automatically run ordinary commands and scripts after host
access is authorized. The switch is device-local, survives app restarts, and
is excluded from vault sync and backups. MCP clients cannot change it.

### Project keys and system credentials

An authorized task can read, create, rotate or transfer a project key, including
during unattended execution. File names such as `.env`, `app.key` and `tls.pem`
do not trigger a blanket ban. Use references to files on the target host where
possible. Literal values in commands can reach approval screens, history and
the configured decision model. Terminal output and file previews can reach
the agent and its provider. Keep values out of reports and snippets.

Before the optional model or any command approval, Serlink rejects recognized
reads of system credentials with `command_blocked` and the non-retryable reason
`system_credential_read`. This applies in Bypass and under session or project
grants. The checks cover known OS password stores, macOS keychains, SSH host
keys and private login keys, including recognized file inputs, shell
redirections and literal reads in inline scripts. Reading public SSH keys
and ordinary project files still follows the existing access rules.
Direct MCP file commands also check the source of a read, hash or transfer.
The check includes resolved local upload sources and known remote store
directories. It does not inspect the contents of ordinary project files.
SFTP approval settings and host restrictions remain in effect.

### Approval scope

Standard mode keeps mandatory confirmation (even under **Allow for Session**) for
file deletion (`rm`, `rmdir`, `unlink`, `find -delete`), destructive
Git/container/database cleanup, service stops, and detected recursive or bulk
deletion in scripts. Bypass mode narrows local confirmation to catastrophic
system or disk operations (such as deleting `/` or core OS trees, recursive
permission changes on core system directories, or mutating disk partitions) and
remote-access lockout actions (host shutdown/reboot, stopping/disabling SSH or
host networking, bringing down primary interfaces or default routes, flushing
firewalls, mass-killing processes, or deleting/overwriting SSH and system login
credentials). Commands and inline scripts (`sh -c`, `python -c`, `node -e`, and
heredoc stdin) are tokenized structurally so comments, quoted prose, and
unrelated language constructs (`del dict['k']`, `delete obj.x`,
`server.shutdown()`, `docker run --rm`, `/etc/passwd` reads, `fdisk -l`) do not
trigger false prompts. These bounded checks do not determine the effects of
arbitrary code or remote executables. Existing disk-destruction and fork-bomb
hard blocks remain non-overridable. Enabled model protection still applies and
may reject a command before approval. Bypass does not skip discovery consent,
first-host access approval, vault unlock, or host-key trust.

Use whole commands with `serlink_exec`, or complete newline-terminated commands
with `serlink_send_input`. Partial input, Tab completion, editing/history controls and bare Enter
are rejected in both modes, even when model protection is disabled, so commands
cannot be split across calls to evade screening. Ctrl-C remains available.
Changing modes invalidates pending executions; denial, timeout, cancellation,
grant revocation and disconnected sessions send no command bytes.

Local checks cannot resolve all symlinks, aliases, dynamically computed paths,
remote executables or terminal state. For unattended work, restrict the remote
account to the files and privileges required for its tasks.

The command dialog offers **Allow Once** and, for commands without detected
destructive operations, **Allow for Session**. The latter covers ordinary
commands and scripts across terminal input and job mode on the current
connection, including different executables and working directories. Detected
destructive operations cannot inherit that grant and do not offer its button.
The permission belongs to that agent's terminal session, is never persisted, and
is cleared by approval/model-setting changes or a new vault unlock generation.
Closing the session or revoking access also ends its use. Model protection and
mandatory dangerous-command review still run on every execution. Notification
approval continues to allow only one execution; operations flagged for
remote-access lockout or session disconnection display an explicit warning in
the confirmation dialog and cannot be approved directly from a notification.

Bypass classifies literal read commands by their actual argv. Search terms or
filenames containing `rm`, `delete` or `mkfs` are data, as are quoted `echo`
arguments; ordinary branch creation (`git checkout -b`, `git switch -c`) and
index-only `git restore --staged` no longer trigger destructive cleanup rules.
Pipelines into interpreters or `xargs` are still checked for explicit destructive
operations; using an interpreter or expansion is not itself a reason to prompt.

Print-only `sed -n '1,120p' file`, a bounded set of `find` query predicates and
explicit `cp -n source destination` / `cp --no-clobber` are also recognized by
argv. Extra execution/write options are checked against destructive-operation rules. Literal
stdout redirection and file operations distinguish quoted data from executable
words: `printf 'rm -rf /' > note.txt` is a file write, not a deletion command.
Appending to shell startup files still requires confirmation.

### Project task approval

For recognized operations submitted with **`mode: "job"`** and an explicit,
canonical absolute **`cwd`** such as `/srv/app`, the full command dialog also
offers **Allow Project Task**. It discloses that the current connection/session
may query, create and replace ordinary project files. After choosing it once,
supported operations in the same directory no longer prompt, even in Standard
mode. This is separate from Bypass and is never enabled by the agent.

Eligible operations include bounded literal queries, non-recursive `cp`,
`mkdir`, `touch`, `tee`, and literal stdout `>` / `>>` targets. For example,
`cp src/a.txt out/a.txt`, `printf 'hello\n' | tee out/note.txt`, and
`printf 'updated' > out/note.txt` can share the grant. Every command and target
in a compound request must qualify. Unknown options, scripts, substitutions,
environment wrappers, local executables, hidden paths and `..` traversal do not
qualify. Neither deletion nor `mv` can inherit the permission. System
directories, filesystem roots and implicit/relative working directories cannot
be selected as task scopes.

The permission belongs to that client's session on that host. A working-directory
or execution-mode change, approval/model settings change, vault unlock-generation
change, session closure or access revocation ends its use. A cancelled/stale
approval cannot seed a grant. Every request still runs the configured model and
the final authorization/cancellation checks before any bytes are sent.
Notifications can only allow one execution; a project grant requires reviewing
the complete disclosure inside Serlink.

**Use only with trusted projects.** Scope matching checks literal command paths;
it does not resolve remote symbolic links, constrain remote tool implementations,
or provide an OS filesystem sandbox. A remote symlink can point outside the
displayed directory. Interactive terminal commands cannot use project task
permissions because their current working directory cannot be established
reliably.

## Decision-model command protection

Open **Settings → MCP / Agent access → Manage → Command protection → Configure**.
Choose a decision provider, configure its model and connection, explicitly agree
to complete-command sharing, then enable protection. The feature is off by default.

| Provider | Default model | Connection and authentication |
| --- | --- | --- |
| TypeSafe / Jev | `jev-1.13.0` | System One at `https://api.typesafe.ai/v1/systemone`; bearer API key |
| Google / Gemini Decision | `gemini-decision-1` | Decisions API at `https://generativelanguage.googleapis.com/v1beta/decisions`; `x-goog-api-key` |
| Cloudflare / Clef | `clef` | Workers AI `/client/v4/accounts/{accountId}/ai/run/@cf/cloudflare/{model}`; account ID and bearer API token. Model names are editable, including `clef-flash`. |
| Local / self-hosted | `clef` | Full System One inference URL; optional bearer API key |

Self-hosted services must accept the System One `model`, `state` and `questions`
request and return `model` and typed `answers`, including the choice,
probabilities and confidence. This is a decision protocol, not a chat-completions
endpoint. The default example is `http://127.0.0.1:8000/v1/systemone`; Serlink does
not start a model server. LAN hosts and HTTPS deployments are also supported.
HTTP sends command text and any key without encryption; use HTTPS on untrusted networks.

Provider, endpoint, API key, consent, model and enablement stay in device-local
secure storage, separately from vault records, sync and backups. Existing Jev
settings remain compatible without a migration or remote schema change. Legacy
settings without current consent cannot contact a provider. Changing the provider,
Cloudflare account or self-hosted URL requires renewed consent and never reuses
the previous recipient's key. Removing the saved key disables model protection and
clears consent. Editing protection keeps existing agent sessions open and
invalidates pending execution permits.

For command review all adapters send only the complete command text and the same typed Choice
question. They do not attach host records, vault credentials, terminal screens
or command output. Secrets embedded in a command are part of its text and are
sent too. Retention depends on the selected provider or self-hosted operator.
The compact **Data & privacy** entry opens the full disclosure and links the selected provider's data terms:
[TypeSafe](https://typesafe.ai/legal/privacy-policy),
[Gemini](https://ai.google.dev/gemini-api/terms), and
[Cloudflare](https://developers.cloudflare.com/workers-ai/platform/data-usage/).
API contracts: [System One](https://docs.typesafe.ai/api/system-one),
[Gemini Decisions](https://aistudio.google.com/docs/decisions-api),
[Clef](https://developers.cloudflare.com/workers-ai/models/clef/).

The enforcement order is:

1. Local hard blocks reject the command without contacting the model.
2. When enabled, the model evaluates every remaining command, including ordinary commands
   in Bypass mode. Only a validated `safe`
   Choice with safe probability ≥ 0.98, dangerous probability ≤ 0.01 and confidence
   ≥ 0.90 passes. Dangerous, uncertain, malformed, oversized and unavailable
   results fail closed. These thresholds are conservative defaults, not a claim
   of measured shell-command detection accuracy.
3. Standard mode confirms commands unless covered by the user's session or
   project grant (while still confirming detected deletion and destructive
   cleanup); Bypass confirms only detected catastrophic system/disk or
   remote-access lockout operations. A model
   result cannot waive mandatory confirmation. Grant, vault, pane and
   configuration revisions are rechecked
   after every asynchronous model/confirmation wait before sending any input.

HTTP calls have bounded deadlines and response sizes, no automatic retries,
no redirects and no command/result caching. Provider error bodies and commands
are not included in errors or diagnostic logs. Concurrent input in a single
session is serialized so assessed commands cannot be interleaved.

Use `serlink_exec` for complete commands. In both approval modes,
`serlink_send_input` rejects partial input, Tab completion, editing/history control sequences,
standalone Enter and text with an unsubmitted suffix. Complete submitted commands
are checked as a whole. Ctrl-C bypasses the input queue and invalidates pending submissions, so a late
safe judgment cannot execute after an interruption. It can interrupt a program or clear
input left in the terminal. If `command_input_reset_required`
is returned, send Ctrl-C, then submit a new complete command. Interactive TUI/REPL
keystrokes may be refused; do not split or disguise commands to bypass a refusal.

Rejections use the existing `command_blocked` code with a bounded detail such as
`system_credential_read`, `command_model_blocked`, `command_model_uncertain`, `command_guard_unavailable`,
`command_guard_changed`, `command_approval_changed`,
`command_approval_unavailable`, `command_input_requires_exec` or
`command_input_reset_required` or `command_input_interrupted`. The same gate protects both HTTP clients and the
stdio helper. Manual typing in the visible user-owned terminal remains outside
MCP screening. Local rules and model judgments are layered checks, not a shell
sandbox, and cannot establish the effects of arbitrary remote state or scripts.

For a billable, synthetic model evaluation without SSH execution, set
`TYPESAFE_API_KEY` in your local environment and run
`dart run tool/check_mcp_command_model.dart` with the project SDK. It checks benign,
opaque, destructive, system credential and prompt-injection examples. No real
model accuracy or latency claim follows from the local fake-provider tests.

For a local packaging check, use the disposable SSH fixture in
`test/fixtures/ssh` with command jobs enabled. Set `SERLINK_SSH_FIXTURE` to
the fixture directory and `SERLINK_TEST_MCP_HELPER` to the absolute path of
the signed helper. Run `flutter test test/features/mcp/agent_session_bridge_test.dart --name 'loopback MCP'`.
The transfer workflow uses the helper with private test discovery and checks
tool parity, job execution and project key I/O using synthetic data. Without
the helper variable the same workflow exercises direct HTTP.

## App Store review notes

The feature stays inside the sandbox (loopback server, user-selected authorization, no helper in the App Store variant). If review ever challenges it, flip `PlatformCapabilities.mcpServer` to direct-only to cut the feature from the App Store build without code surgery.

## Limitations

### Connection diagnostics

The app writes private, rotated JSON-lines logs under
`<Application Support>/Serlink/logs/serlink-YYYY-MM-DD.log` (UTC dates). On macOS
the default directory is
`~/Library/Application Support/com.alkinum.serlink/Serlink/logs/`.

Correlate `mcp.session.open.*`, `workspace.ssh.failure`, and `ssh.*` events by
`sessionId` and `hostId`. `ssh.connect.success` means SSH authentication has
completed; `ssh.shell.ready` means the terminal channel and configured forwards
are ready. Failures include the operation stage, exception type, structured
nested causes, and protocol/OS error codes where available. Transport closure
and shell exit are logged separately, including the remote exit status when
provided. A closed transport alone does not identify who initiated the close.

The MCP error response uses fixed descriptions and known reason codes.
For example, `connect_failed` can distinguish `ssh_agent.sign_rejected`,
`ssh_agent.sign_cancelled`, `ssh.authentication_failed`, `ssh.host_key_rejected`,
`ssh.socket_failed`, `ssh.handshake_failed`, and `ssh.channel_open_failed`.
Unknown connection failures use `connection.failed`. Inspect local diagnostics
for more detail. Raw exception text, workspace messages, paths, host identifiers,
commands, and credentials are excluded from tool errors. Successful terminal
and file results may contain sensitive data.

### Runtime constraints

- Terminal mode uses output quiescence. Use managed jobs for exit codes and paged output.
- Restarting the app closes live management sessions and transfer streams. Saved results can be queried, but live output and remote process control cannot be restored. Reconnection does not prove whether a remote process finished.
- Local `mcp.tool` diagnostics record the tool name, request outcome and elapsed time. A returned request can represent a queued task. Check the task itself for completion.
- `notifications/cancelled` withdraws pending approvals through both transports; cancellation cannot undo commands already sent.
- Direct HTTP configurations require the desktop app to be running. Independent startup and on-demand app launch are provided by the stdio configuration in direct macOS builds.
