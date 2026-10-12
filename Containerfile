# syntax=docker/dockerfile:1.7
# Source of truth: SCRIPTS/githubactions. Generated copies are overwritten.
ARG THUNDERBIRD_IMAGE=docker.io/jlesage/thunderbird:v26.08.2@sha256:dfcd55a5a4b59d7623130fc16fe4fe8e2f3ede8fe3c8650b91af10c7780160ec
FROM ${THUNDERBIRD_IMAGE}

ARG THUNDERBIRD_MCP_SOURCE=safrano9999/thunderbird-mcp@main
ARG THUNDERBIRD_MCP_VERSION
ARG THUNDERBIRD_MCP_COMMIT
ARG SUPERGATEWAY_VERSION=4.1.0
ENV THUNDERBIRD_MCP_INLINE_ATTACHMENTS_ONLY=true

LABEL org.opencontainers.image.title="Thunderbird MCP" \
      org.opencontainers.image.source="https://github.com/safrano9999/thunderbird-mcp-image" \
      org.opencontainers.image.version="${THUNDERBIRD_MCP_VERSION}" \
      io.safrano9999.mcp.source="https://github.com/safrano9999/thunderbird-mcp" \
      io.safrano9999.mcp.revision="${THUNDERBIRD_MCP_COMMIT}"

RUN add-pkg nodejs npm \
    && npm install --global --omit=dev "supergateway@${SUPERGATEWAY_VERSION}" \
    && npm cache clean --force \
    && node -e 'const fs = require("fs"); for (const mode of ["Stateful", "Stateless"]) { const file = `/usr/local/lib/node_modules/supergateway/dist/gateways/stdioTo${mode}StreamableHttp.js`; const source = fs.readFileSync(file, "utf8"); const original = "express.json({ limit: " + String.fromCharCode(39) + "4mb" + String.fromCharCode(39) + " })"; if (source.split(original).length !== 2) throw new Error(`Unexpected Supergateway parser in ${file}`); fs.writeFileSync(file, source.replace(original, "express.json({ limit: 32 * 1024 * 1024 })")); }'

# Prepared and verified from the fork by GitHub Actions.
COPY build/mcp/ /opt/thunderbird-mcp/
COPY rootfs/ /
RUN cd /opt/thunderbird-mcp && sha256sum -c SHA256SUMS \
    && mkdir -p /exchange /usr/lib/thunderbird/distribution/extensions \
    && ln -s /opt/thunderbird-mcp/thunderbird-mcp.xpi /usr/lib/thunderbird/distribution/extensions/thunderbird-mcp@tkasperczyk.dev.xpi \
    && chmod 0755 mcp-bridge.cjs /etc/cont-init.d/55-thunderbird-mcp.sh \
        /etc/services.d/thunderbird-mcp/run /etc/services.d/thunderbird-mcp/is_ready

EXPOSE 5800 8000
