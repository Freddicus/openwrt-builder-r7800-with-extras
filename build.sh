#!/bin/sh
# Build the AP image. Used by GitHub Actions; also works on any x86_64 Linux
# machine with Docker (an ARM host needs amd64 emulation).
#
#   SSH_AUTHORIZED_KEYS="$(cat ~/.ssh/id_ed25519.pub)" ./build.sh
#
# Set OPENWRT_VERSION to override the version in the Dockerfile.
# Output lands in ./out/. The image contains no secrets.
set -eu
cd "$(dirname "$0")"

# The image only accepts SSH keys and has a random root password, so building
# one without a key would lock you out. Key comments (often an email address)
# are dropped.
keys=$(printf '%s\n' "${SSH_AUTHORIZED_KEYS:-}" |
	sed -nE 's/^(.*((ssh|ecdsa|sk)-[^ ]+) +[A-Za-z0-9+\/=]+).*$/\1/p')
if [ -z "$keys" ]; then
	echo "Set SSH_AUTHORIZED_KEYS to at least one public key (see README.md)." >&2
	exit 1
fi

rm -rf .render out
mkdir -p .render out
cp -a files .render/files
cp ap.conf .render/files/etc/ap.conf
mkdir -p .render/files/etc/dropbear
printf '%s\n' "$keys" > .render/files/etc/dropbear/authorized_keys
chmod 600 .render/files/etc/dropbear/authorized_keys
chmod 755 .render/files/etc/uci-defaults/*

docker build --platform linux/amd64 -t r7800-imagebuilder \
	${OPENWRT_VERSION:+--build-arg "OPENWRT_VERSION=$OPENWRT_VERSION"} .
docker run --rm --platform linux/amd64 \
	-v "$PWD/.render/files:/files:ro" -v "$PWD/out:/out" \
	r7800-imagebuilder
