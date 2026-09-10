# Thunderbird MCP container

Private combined image based on `jlesage/thunderbird:v26.08.1`. It contains
Thunderbird MCP `v0.7.4` with the large-attachment Base64 validation fix
(package `0.7.4.1`), its Node bridge, and Supergateway `3.4.3`.

Image: `ghcr.io/safrano9999/thunderbird-mcp-alpine:latest`

Endpoints:

- Thunderbird web UI: `http://127.0.0.1:11120`
- MCP Streamable HTTP: `http://127.0.0.1:11121/mcp`
- MCP health check: `http://127.0.0.1:11121/healthz`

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

The upstream extension saves decoded incoming attachments below
`/tmp/thunderbird-mcp/<message-id>/`; it does not currently accept a custom
save directory.

Run `./setup.sh` to configure and pull the private GHCR image. Container builds
and pushes are performed exclusively by GitHub Actions. The script prints the
Quadlet link command but does not install or start the user service
automatically.
