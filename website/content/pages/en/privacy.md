---
title: "Privacy policy"
description: "How the app and this website handle information."
---

Updated: 29 December 2026


Serlink is an SSH terminal and SFTP workspace. The app does not require a Serlink account. This policy describes the app's current data handling.




## Your local workspace


Host profiles, credential material, snippets and workspace records are stored in an encrypted local vault. Device-local secrets use the operating system's secure storage. Optional biometric unlock protects a random device key; the vault passphrase is not saved by that feature. Serlink does not receive biometric templates.


Terminal data is used to display your remote session. Downloaded files and exported plaintext metadata are stored where you select them; those files are not covered by vault encryption. Protect your exported files separately. Locking the vault prevents new credential access but does not disconnect already-established SSH/SFTP sessions or transfers.




## Servers and optional sync


When you connect, authentication data, commands and files are sent to your chosen SSH/SFTP server. The server operator can process that data under its own policies. The Mac connects directly to SSH and SFTP servers. Optional AI Watch traffic between your devices is described below.


iCloud sync uses Apple's CloudKit private database. WebDAV sync uses an endpoint you configure. Sync uploads encrypted vault snapshots and operational object metadata; the app's vault keys are not uploaded by the sync service. Apple or your WebDAV operator may process service and connection metadata under their policies. Disabling sync stops future app sync; it does not erase existing remote copies.




## Optional AI Watch

[AI Watch](/docs/watch) uses the iPhone camera to read a code locally. The app does not save or upload camera frames. Pairing exchanges public keys and random routing identifiers. Pairing secrets use device-local Keychain storage. The iPhone uses a biometric-protected signing key. SSH authentication remains on the Mac. If you allow reconnection, the Mac retains the selected separate key in memory through vault lock until the watch ends.

Watch messages can include host and login details, tasks, commands, output excerpts and approvals. They are encrypted between the paired devices and travel through your private iCloud database or a relay you choose. Providers can see connection and routing metadata, times and sizes. Private iCloud uses replaceable records independent of vault sync. Optional notifications have generic text. Interactive terminal traffic uses the live relay only. Revocation attempts to remove iCloud records and alerts. Offline or failed cleanup can leave data behind.

New pairings default to **Serlink relay**, operated by Serlink on Cloudflare at `relay.serlink.alkinum.com`. Requesting a QR code sends an empty request to create a random room with separate transport tickets for each device. The service can process IP addresses, routing identifiers, public pairing data, connection times and traffic sizes. You can instead choose private iCloud or deploy your own relay.

The official and self-hosted Cloudflare Worker implementations forward messages live without storing their contents. They retain admission timestamps and counters for about 25 hours from the last connection, subject to cleanup delays. If you enable iCloud approval alerts on the Mac, it writes a random signal to a separate private iCloud record. The paired iPhone signs decisions. No Apple push token is shared with the relay.

If you enable Codex, the local CLI sends the task, recent exit status and check counts to the configured model service. Optional output sharing includes a filtered excerpt of up to 1,800 characters. Filtering can miss secrets. Model command protection, when enabled, separately evaluates scripts using its selected provider. The Mac keeps up to 24 local status receipts per pairing without command text or output. These include the source, time and outcome of recent reviews. The paired iPhone can request up to eight recent decisions even with notifications off. Removing the pairing clears this history on the Mac. Paused MCP host identifiers are kept locally across restarts until you resume access or reset the vault.


## Diagnostics and external agents


Serlink has no advertising or analytics SDK and does not automatically upload diagnostic logs to its developer. Diagnostic exports are local, redact sensitive connection information and omit terminal output. If you send an export to support, review the files and remove anything private first.


The macOS MCP endpoint asks for client approval before sharing host and connection information. Approval covers discovery, new sessions and control of existing terminal and SFTP connections on all hosts, including existing terminal history. It is saved on this device across restarts. Restrict hosts or revoke access in Settings → MCP / Agent access. Strict host privacy limits host listings to names and IDs. Other settings may share addresses, usernames, tags, paths and connection options. Discovery excludes startup commands and stored credential records. Authorized agents may send shared metadata, terminal output, snippets or file information to their AI providers under their own settings and policies.

Serlink encrypts activity details locally and excludes them from sync. Each vault keeps up to 2,000 tool calls, 500 managed commands and 500 batches. Records can include client names, operations, timestamps, identifiers, status and exit codes. They exclude command text, snippet contents, output and file paths. Agents can retrieve records under their current grant. You can review and clear records in Agent activity. Transfer history is separate, contains paths and can be retrieved for the same host under the same grant.

Model command protection is off by default. Enabling it requires explicit consent to send complete commands to your selected service for risk assessment. Commands can contain passwords, tokens, addresses or personal information and are sent without automatic redaction. Serlink does not attach host records, stored SSH credentials, terminal screens or command output.

SFTP model review is a separate opt-in. It can be enabled even if command review is off. The selected service receives the operation, local and remote paths, names in upload manifests, sizes, permissions and transfer options. Paths can contain personal or confidential information. Serlink excludes file contents, text to write and host records. Choose Standard in SFTP approval to stop sharing.

Both use the configured TypeSafe, Google Gemini, Cloudflare or self-hosted service. Its data retention terms apply. The API key is sent to that service for authentication. Settings, keys and consent stay in device-local secure storage outside vault sync and backups. Changing the provider, account, endpoint, model or API key requires fresh SFTP consent.

TypeSafe may process and retain command content, account identifiers and request usage information to provide and secure its service, bill usage and generate service telemetry. Requests are associated with your TypeSafe account. Zero data retention is not guaranteed and depends on the applicable account agreement. TypeSafe states that customer requests and responses are not used to train Jev. See TypeSafe's privacy policy and retention guidance for its processing and deletion terms. Serlink's developer does not receive these commands or your API key.

[TypeSafe privacy policy](https://typesafe.ai/legal/privacy-policy)

[Request retention](https://help.typesafe.ai/articles/5974925716-how-is-submitted-data-used-or-retained)

Mac App Store MCP downloads are first saved in the app's private storage. Use Export in Transfers to save a completed file through the native Save panel. Direct-edition MCP downloads use a fresh folder in Downloads. These downloaded files are not vault-encrypted; deleting a transfer-history entry alone does not delete its downloaded file.




## Control, retention and deletion


You control host records, credentials, snippets, backups, exported files, sync destinations and agent authorizations. Local records remain until you delete or reset them. Remote data and backups have separate lifetimes: use the remote-data controls or your provider to delete them, and remove exports and backups separately. Keep recovery keys safe; the developer cannot recover an unknown vault passphrase without your recovery key.




## Contact and updates


For privacy questions, use the contact published on the [support page](/support). This policy will be updated if the app's data handling changes.



## This website and support

This website at **serlink.alkinum.com** serves static pages and product images. Documentation search runs in your browser. It contains no analytics, advertising pixels, account system or remote font requests. The host still receives requests for pages and assets and may process network metadata to deliver and secure the service. Your theme preference is saved in browser local storage; clearing site data removes it.

The support form sends your email address, selected topic, subject, message, language and any optional app/device information to our OnFire support system hosted on Cloudflare. Authorized staff use them to handle your request. The form has no file upload and does not access diagnostics, terminal output or vault data automatically. Cloudflare Turnstile processes browser, device and network signals to prevent abuse; we also use IP addresses to limit attempts. Keep credentials and recovery material out of messages. Use the support form to request access or deletion of support records; we may need to verify your request. Records are kept as needed to resolve requests and meet legal obligations.

GitHub links lead to an external service governed by its own policy. GitHub issues are public; use the support form for private security or privacy reports.
