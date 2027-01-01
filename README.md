<h1 align="center">XHTTP Relay Deployer for Vercel</h1>

<p align="center">
  <a href="CHANGELOG.md#210---2027-01-01"><img alt="Version 2.1.0" src="https://img.shields.io/badge/version-2.1.0-22a6f2?style=for-the-badge"></a>
  <img alt="Windows, Linux, and macOS" src="https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-555?style=for-the-badge">
  <img alt="PowerShell 5.1 and 7+" src="https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-2671be?style=for-the-badge&logo=powershell&logoColor=white">
  <img alt="Vercel REST API" src="https://img.shields.io/badge/Vercel-REST%20API-000?style=for-the-badge&logo=vercel&logoColor=white">
</p>

<p align="center">
  <a href="CHANGELOG.md#210---2027-01-01">New in 2.1.0</a> ·
  <a href="Anti-Ban-Tutorial.md">راهنمای فارسی</a> ·
  <a href="https://t.me/B3hnamR">Telegram updates</a>
</p>

Deploy an HTTP streaming relay on your own Vercel team from one terminal menu. Choose a Node.js function or an edge rewrite, verify the production hostname, and generate a client link. A custom domain is optional.

## Quick start

Have a [Vercel token](https://vercel.com/account/tokens) with team access, a backend you own or manage, and its inbound path ready.

**Windows** · [Download the ZIP](https://github.com/B3hnamR/XHTTPRelayECO/archive/refs/heads/master.zip), extract it, and double-click [`Run-XHTTPRelayDeploy.bat`](Run-XHTTPRelayDeploy.bat).

**Linux / macOS** · Paste this one line into Bash or Zsh to install and launch without sudo.

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/B3hnamR/XHTTPRelayECO/master/install.sh)
```

Run the same command again to reopen the manager or pick up a newer release. Already cloned the repository? Run `bash manager.sh` inside it.

1. Sign in, check your team and plan, then select **[6] Create and deploy**.
2. Enter the backend origin, such as `https://backend.example.com:8443`, and the inbound path, such as `/api`.
3. Choose a build, review the settings, and confirm. After verification, enter your **client UUID** to generate the link.

| Build | Choose it for | Backend connection |
|---|---|---|
| **Node.js** | Function regions and duration controls | HTTP or HTTPS, including optional self-signed TLS |
| **Rewrite** | Edge forwarding without a Node function | HTTP or HTTPS with a publicly trusted certificate |

> [!IMPORTANT]
> Keep your Vercel token and client link private. Local logs and Rewrite snapshots can include the full backend URL. Review them before sharing.

## Using the manager

<details>
<summary><strong>Terminal preview and shortcuts</strong></summary>

The menu uses two columns on wider terminals and stacks actions on smaller screens.

```text
  XHTTP RELAY   /   Vercel                                               v2.1.0
  ─────────────────────────────────────────────────────────────────────────────
  Account   dev                                                  Profile / work
  Team      example-team                                                    Pro
  Project   project-01                                           Alias verified

  WORKSPACE  ──────────────────────────────────────────────────────────────────
  [1]  Sign in with token               [2]  Switch profile
  [3]  Account details                  [4]  Usage and billing
  [15] Switch team                      [5]  Browse projects

  RELAY  ──────────────────────────────────────────────────────────────────────
  [6]  Create and deploy                [7]  Open project
  [8]  Environment variables            [9]  Redeploy
  [10] Custom domains                   [11] Client template

  DELETION  ───────────────────────────────────────────────────────────────────
  [12] Selected project                 [13] All team projects
  [14] Saved profile
  ─────────────────────────────────────────────────────────────────────────────
  Enter opens project tools   [9] Redeploy                               [0] Exit
```

- **[5] Browse projects** shows details. **[7] Open project** selects a project and opens its actions.
- Search with `/text`, reset with `/`, and change pages with `N` or `P`. An asterisk marks the selected project.
- At the main menu, press **Enter** to reopen the selected project's actions. Use `Q` or `0` to exit.
- **[15] Switch team** clears the selected project. Verify the new team before making changes.
- **[13] All team projects** permanently deletes every listed project in the selected team, including unrelated projects. The manager checks ownership and pagination, lists the projects, and requires confirmation followed by the exact phrase `DELETE ALL`.

</details>

<details>
<summary><strong>Installation requirements and platform support</strong></summary>

| Platform | Requirements |
|---|---|
| Windows 10 or 11 | Windows PowerShell 5.1 or PowerShell 7. The batch launcher changes execution policy only for its own process. |
| Linux or macOS | Bash and PowerShell 7. For automatic installation, use `tar` and either `curl` or `wget`. The quick-start command uses `curl`. |

Review [`install.sh`](install.sh) before running downloaded code. It uses `curl` and either `sha256sum` or `shasum` to download and verify the two manager files from a tagged release. Each version has its own folder under `${XDG_DATA_HOME:-$HOME/.local/share}/XHTTPRelayECO/`. The installer reuses matching files and stops if local edits are detected. Older versions, logs and snapshots stay in place. Saved profiles are shared across versions.

[`manager.sh`](manager.sh) uses an existing `pwsh` or installs a user-local copy without sudo. It selects a runtime for Linux x64 or ARM64, musl x64, or macOS x64 or ARM64. If the runtime check fails, install PowerShell 7 with your package manager and run the launcher again.

Both launchers run [`XHTTPRelayDeploy.ps1`](XHTTPRelayDeploy.ps1). To run it directly with PowerShell 7, use `pwsh -NoProfile -File ./XHTTPRelayDeploy.ps1`.

</details>

<details>
<summary><strong>Accounts, encrypted profiles and billing</strong></summary>

**[1] Sign in** with your Vercel token. **[2] Switch profile** loads a saved login. **[3] Account details** shows your identity and team. All project operations use an explicit team ID, including Hobby projects. If you previously selected Personal, choose the team that owns your projects.

**[4] Usage and billing** displays dashboard metrics when Vercel confirms the selected team. Missing quotas remain unknown. For Pro and Enterprise teams with billing access, the manager also summarizes seven days of recorded charges by currency.

| Platform | Saved token | Protection |
|---|---|---|
| Windows | `%USERPROFILE%\.xhttp-relay\profiles\<name>.dat` | DPAPI for the current Windows user |
| Linux / macOS | `~/.xhttp-relay/profiles/<name>.dat` | AES-256 with a local key in `~/.xhttp-relay/profiles/.vaultkey` |

On Linux and macOS, the profile directory uses mode `700` and saved files use `600`. Anyone with both a token file and its key can decrypt the token. If the key is missing or damaged, restore the original from a private backup.

The `<name>.scope.json` file remembers the team separately. The manager rechecks membership on login and migrates an older `token.dat` into a profile named `default`. **[14] Saved profile** deletes the local profile and its team preference. Revoke a token separately in [Vercel settings](https://vercel.com/account/tokens).

</details>

<details>
<summary><strong>Backend settings, TLS and redeployment</strong></summary>

Use **[8] Environment variables** to change settings, then **[9] Redeploy** to apply them.

| Variable | Example | Purpose |
|---|---|---|
| `BACKEND_URL` | `https://backend.example.com:8443` | Origin only. Put the path in the next field. |
| `RELAY_PATH` | `/api` | Match the client and backend inbound path. The manager uses it for links and health checks. |
| `ALLOW_INSECURE` | `0` | Node HTTPS only. Set to `1` to skip certificate verification for a self-signed backend. |

Both builds forward the incoming path unchanged. For example, `/api/session` reaches the same path on the backend. The configured path does not restrict which routes the relay forwards.

The client connects to Vercel over TLS on port 443. HTTP leaves the separate backend connection unencrypted. For HTTPS, keep certificate verification enabled whenever possible. Rewrite always verifies backend HTTPS certificates.

Node reads the backend from the deployment environment. Rewrite stores the origin directly in `vercel.json`. Changing modes creates a separate local snapshot for each build.

</details>

<details>
<summary><strong>Client configuration, custom domains and CDN addresses</strong></summary>

After deployment, the manager uses the assigned production alias for the address, TLS SNI and Host header. Enter a client UUID or press Enter for a placeholder. Replace the placeholder before importing the link.

```
vless://<uuid>@xhttp-relay-prod.vercel.app:443?security=tls&sni=xhttp-relay-prod.vercel.app&fp=chrome&host=xhttp-relay-prod.vercel.app&type=xhttp&mode=auto&path=%2Fmypath&encryption=none#xhttp-relay-prod
```

**[11] Client template** lets you customize the host, path, protocol, transport, fingerprint, mode and display name. It prints a share link and JSON.

**[10] Custom domains** lists, adds, verifies or removes domains. Apply the DNS records Vercel returns and check verification again. The client generator offers verified custom domains alongside the Vercel hostname.

**CDN addresses** can change. Prefer the assigned hostname. To see the current IPv4 records for your deployment, run `nslookup -type=A <your-project>.vercel.app` after replacing the placeholder. If testing a returned IP as the client address, keep Host and SNI set to the verified hostname. A network prefix does not guarantee that every address serves your project. [Vercel Anycast routing](https://vercel.com/docs/fundamentals/infrastructure) determines which edge handles the connection.

</details>

## Operations and troubleshooting

<details>
<summary><strong>Function regions, duration and caching</strong></summary>

Node builds suggest a region using DNS and an IP geolocation lookup of the backend. Enter a listed number or region code, separate multiple choices with commas, or use `C` for custom codes. The picker still works if the lookup fails.

| Plan | Function regions | Suggested duration | Standard Fluid limit |
|---|---|---|---|
| Hobby | 1 | 60 s | 300 s |
| Pro / Pro Trial | Up to 3 | 300 s | 800 s |
| Enterprise | All available | 300 s | 800 s |

New Node projects use Fluid compute. Unknown plans use a conservative 60-second limit. See Vercel's [region limits](https://vercel.com/docs/functions/configuring-functions/region#limits) and [duration settings](https://vercel.com/docs/functions/configuring-functions/duration).

The manager writes regions to project settings and `vercel.json`, then compares the result with deployment metadata. Changing project defaults can affect subsequent deployments even if a build fails. A mismatch or missing region data stops automatic client link generation.

Rewrite runs at the edge. It uses [Vercel's cache opt-out](https://vercel.com/docs/routing/rewrites#disabling-caching-for-rewrites-to-external-origins) with `x-vercel-enable-rewrite-caching: 0` and `no-store` headers.

</details>

<details>
<summary><strong>Health checks and common errors</strong></summary>

Run the optional post-deployment check or open **[7] → [5]**. A GET to the configured path checks HTTP reachability. Test authentication separately in your client.

| Symptom | What to check |
|---|---|
| Team or project missing | Check the token's permissions. Refresh teams with **[15]** and confirm the owner. |
| Environment write failed | Check permissions and the production variables in **[8]**. The project may already exist. Reopen it with **[7]**. |
| Build failed | Inspect the build events in the local log. Check allowed regions and duration. |
| Build ready, no client link | Check the production alias and Node region verification. Reopen the project after alias assignment. |
| HTTP 404 | A plain GET can return 404 on a working endpoint. Compare the client and backend paths, then test in the client. |
| HTTP 502 | Check backend reachability, port and TLS trust. A self-signed HTTPS backend requires Node mode with the appropriate setting. |
| Redirect or platform error | Check deployment protection, domain routing and the `x-vercel-error` header. |
| Stream cuts off | Check Node duration limits and any intermediary proxy buffering. |
| Settings appear unchanged | Redeploy after editing variables. Verify the project and production alias. |

The manager decodes `x-vercel-id` to distinguish the ingress edge from the function region when both are reported. A single region identifies only the edge.

</details>

<details>
<summary><strong>Deployment logs and local snapshots</strong></summary>

Each deployment writes a timestamped log with configuration, build events and verification results. Generated files are inspection copies. The manager regenerates the upload from its settings on each deploy.

```text
logs/deploy-<project>-<YYYYMMDD-HHmmss>.log
projects/<project>/node/
  package.json
  vercel.json
  api/relay.js
projects/<project>/rewrite/
  vercel.json
```

Older snapshots stay in place. Git ignores `logs/` and `projects/`. Review both before sharing, especially Rewrite files that include the backend origin.

</details>

<details>
<summary><strong>Vercel API endpoint reference</strong></summary>

| Operation                    | Method | Endpoint                                            |
|------------------------------|--------|-----------------------------------------------------|
| Validate token / current user| GET    | `/v2/user`                                          |
| List teams                   | GET    | `/v2/teams`                                         |
| List projects                | GET    | `/v10/projects` |
| Update Function regions      | PATCH  | `/v9/projects/{idOrName}` |
| Confirm production target | GET | `/v9/projects/{idOrName}` |
| Create project               | POST   | `/v11/projects`                                     |
| Delete project               | DELETE | `/v9/projects/{idOrName}`                           |
| List env vars                | GET    | `/v10/projects/{idOrName}/env` |
| Read encrypted value         | GET    | `/v1/projects/{idOrName}/env/{id}` |
| Upsert env var               | POST   | `/v10/projects/{idOrName}/env?upsert=true`          |
| Delete env var               | DELETE | `/v9/projects/{idOrName}/env/{envId}`               |
| Create deployment (inline)   | POST   | `/v13/deployments`                                  |
| Verify deployment and alias  | GET    | `/v13/deployments/{idOrUrl}` |
| List domains                 | GET    | `/v9/projects/{idOrName}/domains` |
| Remove domain                | DELETE | `/v9/projects/{idOrName}/domains/{domain}` |
| Add domain                   | POST   | `/v10/projects/{idOrName}/domains`                  |
| Domain status                | GET    | `/v9/projects/{idOrName}/domains/{domain}`          |
| Verify domain                | POST   | `/v9/projects/{idOrName}/domains/{domain}/verify`   |
| Build events / logs          | GET    | `/v3/deployments/{idOrUrl}/events?builds=1`         |
| Scope plan (best-effort)     | GET    | `/v2/teams/{teamId}` · `/v2/user`                   |
| Scope usage summary          | GET    | `https://vercel.com/api/usage-summary`              |
| Billing charges (JSONL)      | GET    | `/v1/billing/charges` |

Team-scoped requests include `teamId`. The dashboard summary uses the same bearer token at `vercel.com`.
The manager retries transient GET failures up to twice. It never automatically retries writes.

</details>

<details>
<summary><strong>Tests and release history</strong></summary>

Run `pwsh -NoProfile -File tests/Manager.Tests.ps1` for offline regression checks.
On Linux with PowerShell 7 installed, `bash tests/linux-smoke.sh` runs those checks and exercises
the launcher, menu, encrypted profiles, file permissions and both build snapshots in a temporary home.
On Windows, `powershell.exe -NoProfile -File tests/Manager.Tests.ps1` exercises Windows PowerShell 5.1.
With Python, `jsonschema`, and PowerShell 7 installed, run `python tests/validate_schemas.py` to check
mock requests against Vercel's current public schemas. These tests require no account or token.

See the [changelog](CHANGELOG.md) for the v2.1.0 updates and the [v2.0.0 migration notes](CHANGELOG.md#200---2026-07-27) for changes since v1.3.8.

</details>

<details>
<summary><strong>Support the project</strong></summary>

💖 If XHTTP Relay Deployer has been useful to you, donations help support continued development,
testing, and maintenance.

| Asset / network | Donation address |
|-----------------|------------------|
| TRON | `TVEKp9cAU97PGfvWse7BxseeiwfCVyRef4` |
| USDT - TRC20 | `TVEKp9cAU97PGfvWse7BxseeiwfCVyRef4` |
| USDT - BEP20 | `0x34E90a9476028F15064EE8fa6aa7c1b4dDE3f480` |
| TON | `UQAuXUNyd4Sfvhm59Ef27UNC46oEBrVys5Ud7VLzqZOj5O13` |

**Check the asset and network before sending. Blockchain transfers are irreversible.**

</details>
