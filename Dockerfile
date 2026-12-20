# OpenWrt Image Builder for the Netgear R7800 (ipq806x/generic).
# No compiling: the Image Builder assembles official, signed packages into a
# custom image in a few minutes. It is x86_64-only; on an ARM host (Raspberry
# Pi) Docker runs it under emulation (see build.sh).
FROM --platform=linux/amd64 debian:bookworm-slim

ARG OPENWRT_VERSION=25.12.6
ARG TARGET=ipq806x/generic

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential ca-certificates curl file gawk gettext git \
      libncurses-dev libssl-dev python3 python3-setuptools rsync \
      unzip wget xsltproc zlib1g-dev zstd \
    && rm -rf /var/lib/apt/lists/*

# Download the Image Builder and verify it against the release's sha256sums.
WORKDIR /build
RUN set -eu; \
    base="https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/${TARGET}"; \
    tarball="openwrt-imagebuilder-${OPENWRT_VERSION}-$(echo ${TARGET} | tr / -).Linux-x86_64.tar.zst"; \
    curl -fsSLO "$base/$tarball"; \
    curl -fsSL "$base/sha256sums" | grep " \*\?$tarball\$" | sed 's/ \*/  /' | sha256sum -c -; \
    tar --zstd -xf "$tarball" --strip-components=1; \
    rm "$tarball"

COPY packages.txt /build/packages.txt
COPY entrypoint.sh /build/entrypoint.sh
ENTRYPOINT ["/build/entrypoint.sh"]
