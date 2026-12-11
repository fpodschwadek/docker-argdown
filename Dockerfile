# Argdown command line tool (https://argdown.org) in a Node container.
#
# Usage: mount the directory with your .argdown files at /data and pass the
# Argdown arguments, e.g.
#   docker run --rm -v ./:/data <image> map example.argdown ./out

# Node 26 is the active LTS line (until October 2027, supported until April
# 2029); @argdown/cli 2.x needs Node >= 22.11.
# Argdown itself is pure JavaScript/WebAssembly (Graphviz runs as WASM); the
# image export plugin uses sharp, which ships prebuilt binaries for Alpine
# (musl) on amd64 and arm64.
FROM node:26-alpine

# Fonts for the raster export (PNG, JPG, WebP): sharp renders the map's SVG
# text through fontconfig, and without fonts every glyph becomes a box.
# Argdown's maps ask for Arial; Liberation Sans has the same metrics, so the
# text fits the node sizes Graphviz computed.
#
# sharp bundles its own, older fontconfig, which cannot parse the config
# fragments of Alpine's newer fontconfig (pulled in by the font package) and
# prints dozens of warnings on every export. It reads them from
# /usr/share/fontconfig/conf.avail even when pointed at another config file,
# so they are removed and replaced by a minimal config. Nothing else in the
# image uses fontconfig.
RUN apk add --no-cache font-liberation \
    && rm -rf /etc/fonts/conf.d /usr/share/fontconfig/conf.avail
COPY fonts/fonts.conf /etc/fonts/fonts.conf

ARG ARGDOWN_VERSION=2.0.0
# Plugin for PNG, JPG and WebP export of argument maps.
ARG ARGDOWN_IMAGE_EXPORT_VERSION=2.0.1

LABEL org.opencontainers.image.title="Argdown" \
      org.opencontainers.image.description="Node container with the Argdown command line tool" \
      org.opencontainers.image.licenses="EUPL-1.2"

# Install globally as root, then drop the npm cache to keep the image small.
# The packages' licence files in node_modules are kept on purpose.
RUN npm install --global \
        "@argdown/cli@${ARGDOWN_VERSION}" \
        "@argdown/image-export@${ARGDOWN_IMAGE_EXPORT_VERSION}" \
    && npm cache clean --force

# Run as the unprivileged user that the Node image provides (uid/gid 1000).
USER node
WORKDIR /data

ENTRYPOINT ["argdown"]
CMD ["--help"]
