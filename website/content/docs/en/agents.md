---
title: "MCP & agent access"
description: "Authorize an external agent to use app-owned SSH sessions."
order: 7
---

## How access works

On macOS, Serlink exposes an authenticated loopback MCP endpoint. External agents request sessions through it; you approve access in the app. Serlink handles SSH sign-in without returning saved passwords or private keys to the agent.

Serlink does not include an AI model. An authorized agent may process terminal contents using its own provider and configuration. Review that agent’s data practices.

To review eligible command requests away from the Mac, see [AI Watch](/docs/watch). The MCP endpoint stays on the Mac.

## Connect a client

Open **Settings → MCP / Agent access**. Copy the HTTP configuration displayed by the running app into your MCP client. The address and token belong to that app run; do not share the token.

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

Both macOS channels support HTTP access. The separate stdio helper is available only in the direct distribution. Use the helper configuration copied by the app rather than guessing its installation path.

## Project keys and system credentials

An authorized agent can read, write and rotate project keys and application secrets, including during unattended work. Prefer file references. Values in commands, output and file previews may reach the agent or its provider. The optional command model also receives the full command.

Before execution, Serlink blocks recognized reads of system credentials such as login keys, the OS password database and macOS keychains. This applies even in Bypass mode. The error `system_credential_read` ends the attempt. Local checks cannot resolve every dynamic script or symbolic link. Limit the remote account to the access the task needs.

## Model command protection

In **Settings → MCP / Agent access → Manage → Command protection → Configure**, choose TypeSafe Jev, Google Gemini Decision, Cloudflare Clef or a self-hosted endpoint. TypeSafe defaults to `jev-1.13.0`. To review terminal commands, agree to share full commands and enable command review. The provider receives the complete command, which may contain secrets or personal data. The key and settings stay in device-local secure storage outside vault sync and backups. See the [privacy policy](/privacy).

Local hard blocks always apply. Dangerous or uncertain model judgments, unavailable
providers and malformed responses block execution, even after a local rule was
approved for the session. Use complete commands with `serlink_exec`; partial input,
history controls and standalone Enter are blocked while model protection is enabled.
Ctrl-C remains available. These checks are not a shell sandbox or a safety guarantee.

## SFTP approval

In **Settings → MCP / Agent access → Manage → SFTP approval**, choose how Serlink handles file requests from authorized agents on this device. Terminal approval is separate.

- **Standard** asks before each upload, text preview and file change. Listings, downloads and checksums run without a prompt.
- **Bypass** lets authorized agents upload local files and read, overwrite, delete or change permissions on remote files without a prompt or model review.
- **Automatic model review** checks every file operation, including listings, downloads and checksums. Only a safe decision allows execution. Uncertain decisions and service failures stop the request.

You can leave command review off. Confirm SFTP sharing separately for the selected model. It sees operation details, paths and upload manifests. It cannot inspect file contents. Host restrictions and credential read blocks apply in all modes. Each batch item, retry and continuation follows the current SFTP setting.

## Approve and revoke

Unlock the vault first. The initial client approval covers discovery and new or existing terminal and SFTP sessions on all hosts, including existing terminal history. Serlink remembers the grant on this device across restarts. Restrict hosts or revoke the grant in **Settings → MCP / Agent access → Manage**. Session control and command permissions end when the app quits.

Strict host privacy limits host listings to names and IDs. Other settings can expose addresses, usernames, tags, paths and connection options. Startup commands and stored credentials are excluded from discovery. Remote output and snippets may contain sensitive data.

## Snippets and command results

Use `serlink_list_snippets` to find a snippet and its revision. Reading or changing its contents requires approval. Running it with `serlink_run_snippet` applies the command checks and the snippet’s confirmation setting.

For reliable exit status use `serlink_exec` with `mode: "job"`. Check `serlink_command_status` for completion, errors and the exit code. Terminal silence cannot confirm success. After restart, `serlink_history` can find saved job and batch results under the same grant. If a result is missing or unknown, verify the remote state before taking further action. Live output and process control cannot be restored. View or clear local activity under **Agent activity**.

## Transfers and downloads

Keep SFTP open until the task completes. Resume a paused task with `serlink_transfer_resume`. After restart, reopen the same host and use `serlink_list_transfers` with `includeHistory: true`. Only request a new attempt explicitly. For failed or canceled regular files, `serlink_transfer_continue` verifies existing data, while `serlink_transfer_retry` starts from zero. Both create a new task ID.

Upload continuation reads back the remote prefix for comparison. Download continuation requires the trusted SHA-256 of the entire file. It preserves the partial download and verifies a new copy. Stop on a mismatch.

Mac App Store MCP downloads stage in app-private storage. Use **Export** in
Transfers to save a completed file through the native Save panel. Direct builds
use a fresh directory in Downloads. Downloaded files are not vault-encrypted.
