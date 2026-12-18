# syntax=docker/dockerfile:1.7
# Source of truth: SCRIPTS/githubactions. Generated copies are overwritten.
ARG THUNDERBIRD_IMAGE=docker.io/jlesage/thunderbird:v26.12.1
FROM scratch AS node-release
ADD --checksum=sha256:4fd7c15fdc930ea48cf144bb302ce30a76c81920e36473d087720d0810efe1cd \
    https://nodejs.org/dist/v26.12.1/node-v26.12.1-linux-x64-musl.tar.xz /node.tar.xz

FROM ${THUNDERBIRD_IMAGE}

ARG THUNDERBIRD_MCP_SOURCE=safrano9999/thunderbird-mcp@674395b6a430b9c5e10d3761fd2049b2e78fd24e
ARG THUNDERBIRD_MCP_VERSION
ARG THUNDERBIRD_MCP_COMMIT
ARG SUPERGATEWAY_VERSION=4.1.0
ENV THUNDERBIRD_MCP_INLINE_ATTACHMENTS_ONLY=true

LABEL io.safrano9999.nodejs.version="26.12.1" \
      org.opencontainers.image.title="Thunderbird MCP" \
      org.opencontainers.image.source="https://github.com/safrano9999/thunderbird-mcp-image" \
      org.opencontainers.image.version="${THUNDERBIRD_MCP_VERSION}" \
      io.safrano9999.mcp.source="https://github.com/safrano9999/thunderbird-mcp" \
      io.safrano9999.mcp.revision="${THUNDERBIRD_MCP_COMMIT}"

RUN --mount=type=bind,from=node-release,source=/node.tar.xz,target=/tmp/node.tar.xz \
    apk add --no-cache --upgrade 'ca-certificates>=20261020-r0' 'ca-certificates-bundle>=20261020-r0' \
    && add-pkg libatomic libstdc++ tar xz \
    && tar --extract --xz --file=/tmp/node.tar.xz --directory=/usr/local \
         --strip-components=1 --no-same-owner \
    && ln -s /usr/local/bin/node /usr/bin/node \
    && ln -s /usr/local/bin/npm /usr/bin/npm \
    && ln -s /usr/local/bin/npx /usr/bin/npx \
    && test "$(/usr/bin/node --version)" = "v26.12.1" \
    && npm install --global --omit=dev "supergateway@${SUPERGATEWAY_VERSION}" \
    && npm cache clean --force \
    && node -e 'const fs = require("fs"); for (const mode of ["Stateful", "Stateless"]) { const file = `/usr/local/lib/node_modules/supergateway/dist/gateways/stdioTo${mode}StreamableHttp.js`; const source = fs.readFileSync(file, "utf8"); const original = "express.json({ limit: " + String.fromCharCode(39) + "4mb" + String.fromCharCode(39) + " })"; if (source.split(original).length !== 2) throw new Error(`Unexpected Supergateway parser in ${file}`); fs.writeFileSync(file, source.replace(original, "express.json({ limit: 32 * 1024 * 1024 })")); }'

# Prepared and verified from the fork by GitHub Actions.
COPY build/mcp/ /opt/thunderbird-mcp/
ENV THUNDERBIRD_MCP_PDF_PYTHON=/opt/mail-export/bin/python
RUN apk add --no-cache python3 py3-pip \
    && python3 -m venv --without-pip /opt/mail-export \
    && pip --python /opt/mail-export install --no-cache-dir --only-binary=:all: -r /opt/thunderbird-mcp/scripts/pdf-requirements.txt \
    && printf 'Subject: Smoke\n\nHello\n' | "$THUNDERBIRD_MCP_PDF_PYTHON" -I /opt/thunderbird-mcp/scripts/message_pdf.py default >/tmp/mail.pdf \
    && test -s /tmp/mail.pdf && rm /tmp/mail.pdf
COPY rootfs/ /
RUN cd /opt/thunderbird-mcp && sha256sum -c SHA256SUMS \
    && mkdir -p /exchange /usr/lib/thunderbird/distribution/extensions \
    && ln -s /opt/thunderbird-mcp/thunderbird-mcp.xpi /usr/lib/thunderbird/distribution/extensions/thunderbird-mcp@tkasperczyk.dev.xpi \
    && ln -s /opt/thunderbird-mcp/thunderbird-sync-api.xpi /usr/lib/thunderbird/distribution/extensions/thunderbird-sync-api@safrano9999.xpi \
    && chmod 0755 mcp-bridge.cjs /etc/cont-init.d/55-thunderbird-mcp.sh \
        /etc/services.d/thunderbird-mcp/run /etc/services.d/thunderbird-mcp/is_ready

EXPOSE 5800 8000 8089
