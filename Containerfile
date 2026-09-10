# syntax=docker/dockerfile:1.7

ARG THUNDERBIRD_IMAGE=docker.io/jlesage/thunderbird@sha256:7afa598a6d0c5934391383e60aa8cf9fbd8082a7d2decbf35136b202126222e9

FROM ${THUNDERBIRD_IMAGE}

ARG THUNDERBIRD_MCP_VERSION=0.7.4.1
ARG SUPERGATEWAY_VERSION=3.4.3

LABEL org.opencontainers.image.title="Thunderbird MCP" \
      org.opencontainers.image.description="Browser-based Thunderbird with the pinned Thunderbird MCP extension and HTTP bridge" \
      org.opencontainers.image.source="https://github.com/safrano9999/thunderbird-mcp" \
      org.opencontainers.image.version="${THUNDERBIRD_MCP_VERSION}" \
      org.opencontainers.image.base.name="docker.io/jlesage/thunderbird:v26.08.1" \
      org.opencontainers.image.base.digest="sha256:7afa598a6d0c5934391383e60aa8cf9fbd8082a7d2decbf35136b202126222e9"

RUN add-pkg nodejs npm \
    && npm install --global --omit=dev "supergateway@${SUPERGATEWAY_VERSION}" \
    && npm cache clean --force \
    && node -e 'const fs = require("fs"); for (const mode of ["Stateful", "Stateless"]) { const file = `/usr/local/lib/node_modules/supergateway/dist/gateways/stdioTo${mode}StreamableHttp.js`; const source = fs.readFileSync(file, "utf8"); const original = "app.use(express.json());"; if (source.split(original).length !== 2) throw new Error(`Unexpected Supergateway parser in ${file}`); fs.writeFileSync(file, source.replace(original, "app.use(express.json({ limit: 32 * 1024 * 1024 }));")); }' \
    && mkdir -p \
        /exchange \
        /opt/thunderbird-mcp \
        /usr/lib/thunderbird/distribution/extensions

COPY --chmod=0755 assets/mcp-bridge.cjs /opt/thunderbird-mcp/mcp-bridge.cjs
COPY --chmod=0644 assets/thunderbird-mcp.xpi \
    /usr/lib/thunderbird/distribution/extensions/thunderbird-mcp@tkasperczyk.dev.xpi
COPY rootfs/ /

RUN chmod 0755 \
        /etc/cont-init.d/55-thunderbird-mcp.sh \
        /etc/services.d/thunderbird-mcp/run \
        /etc/services.d/thunderbird-mcp/is_ready \
    && printf '%s  %s\n' \
        '035398212df22cbfeb3c7b5639f05069af95f8626dcc5c786f0003ead9e35985' \
        '/opt/thunderbird-mcp/mcp-bridge.cjs' \
        | sha256sum -c - \
    && printf '%s  %s\n' \
        'ef755cf2a11eea77887fbbf7af42b124ced3127adf5d3af95e94cd2902d2f1e6' \
        '/usr/lib/thunderbird/distribution/extensions/thunderbird-mcp@tkasperczyk.dev.xpi' \
        | sha256sum -c -

EXPOSE 5800 8000
