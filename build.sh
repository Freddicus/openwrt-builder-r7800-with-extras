#!/bin/sh
# Build the shed AP image. Used by GitHub Actions; also works on any x86_64
# Linux box with Docker (on an ARM host it needs amd64 emulation).
#
#   SSH_AUTHORIZED_KEYS="ssh-ed25519 AAAA... me@host" ./build.sh
#
# Output lands in ./out/. The image contains no secrets.
set -eu
cd "$(dirname "$0")"

rm -rf .render out && mkdir -p .render out
cp -a files .render/files
cp ap.conf .render/files/etc/shed-ap.conf
if [ -n "${SSH_AUTHORIZED_KEYS:-}" ]; then
	mkdir -p .render/files/etc/dropbear
	printf '%s\n' "$SSH_AUTHORIZED_KEYS" > .render/files/etc/dropbear/authorized_keys
	chmod 600 .render/files/etc/dropbear/authorized_keys
else
	echo "WARNING: no SSH_AUTHORIZED_KEYS; the image will only allow web/console access" >&2
fi
chmod 755 .render/files/etc/uci-defaults/*

docker build --platform linux/amd64 -t r7800-imagebuilder .
docker run --rm --platform linux/amd64 \
	-v "$PWD/.render/files:/files:ro" -v "$PWD/out:/out" \
	r7800-imagebuilder
