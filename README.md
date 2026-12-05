# Thunderbird MCP container

Private combined image based on `jlesage/thunderbird:v26.11.2` with Supergateway
`4.1.0`. The MCP extension and bridge are built from
[safrano9999/thunderbird-mcp](https://github.com/safrano9999/thunderbird-mcp).

The Containerfile selects the fork and branch in one line:
`ARG THUNDERBIRD_MCP_SOURCE=safrano9999/thunderbird-mcp@main`.
Each GitHub Actions image build reads that setting, checks out the selected
branch once, runs its tests, and packages the extension from that exact commit. No MCP
binaries or bridge copies are maintained in this image repository.
`/opt/thunderbird-mcp/source.json`, the MCP revision image label and
`SHA256SUMS` record the source commit and installed artifacts. Image versions
use `YYYY.M.N`: the UTC year/month and the next monthly number found across
published image and repository tags. Existing versions cannot be overwritten;
`:latest` remains the deployment alias. The container enables
`THUNDERBIRD_MCP_INLINE_ATTACHMENTS_ONLY=true`.

The canonical recipe and workflow live in
`SCRIPTS/githubactions/thunderbird-mcp-image/`. Both Containerfile copies are
generated from that recipe. The workflow creates `build/mcp/` on the GitHub
runner before the image build. MCP source patches belong in the fork;
Supergateway's 32 MiB HTTP adapter configuration remains in this image.

Image: `ghcr.io/safrano9999/thunderbird-mcp-alpine:latest`

Endpoints:

- Thunderbird web UI: `http://127.0.0.1:11120`
- MCP Streamable HTTP: `http://127.0.0.1:11121/mcp`
- MCP health check: `http://127.0.0.1:11121/healthz`
- Internal native scan API (Podman network only): `http://thunderbird-mcp:8089/api`

The standalone Thunderbird Sync API extension serves this port. Set
`THUNDERBIRD_API_TOKEN` in the private Thunderbird environment and use the same
value as `VMAP_THUNDERBIRD_API_TOKEN` in VMAP. With a token, clients on the
private network authenticate with a Bearer header. An empty token limits the
listener to container loopback. Keep the port internal.

`GET /api/scan/status` returns the persisted `lastSuccessfulSyncAt`.
`POST /api/scan` with JSON starts an incoming account check. Poll the status
until the attempt completes. Failed attempts retain the previous successful time.

`/config` is the required persistent Thunderbird profile. Outgoing attachments
for `saveDraft`, `sendMail`, `replyToMessage`, and `forwardMessage` must be inline
objects with `name`, `contentType`, and `base64`. Agents must read the original
file and encode its bytes; local paths and URLs are rejected because the agent
and Thunderbird have separate container filesystems. The tool descriptions and
schemas expose this requirement in English.

Supergateway accepts JSON request bodies up to 32 MiB, matching the Thunderbird
extension. Each attachment may contain at most 25 MiB of encoded Base64, with at
most 20 attachments; all attachments and other fields together must fit within
the 32 MiB request limit. No shared attachment volume is required.

The extension saves decoded incoming attachments below
`/tmp/thunderbird-mcp/<message-id>/`; it does not currently accept a custom
save directory. Returned paths are explicitly marked as Thunderbird-server-local;
they are not readable in a separate agent container without a shared filesystem.

Run `./setup.sh` to configure and pull the private GHCR image. Container builds
and pushes are performed exclusively by GitHub Actions. The script prints the
Quadlet link command but does not install or start the user service
automatically.

### Node.js runtime

Node.js **26.12.1** is installed from the official Linux x64 musl binary
archive, pinned by SHA-256, into the existing Thunderbird Alpine image.
The archive is mounted only at build time. `/usr/bin` compatibility links
preserve the service scripts. GitHub Actions verifies the exact version,
absence of Alpine Node packages, and the existing GUI/MCP behavior.
Supergateway 4.1.0, the 32 MiB parser patch and Thunderbird settings remain
unchanged.
