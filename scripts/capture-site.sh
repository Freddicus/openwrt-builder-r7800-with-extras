#!/bin/sh
# Run BEFORE a clean install, from a computer whose SSH key the AP accepts.
# Copies what the public image leaves out into a root-only folder on this
# computer: SSID, Wi-Fi key, root password hash, SSH host keys, hostname,
# time zone, DNS servers and any per-band MAC deny lists. Prints no values.
set -eu
. "$(dirname "$0")/../ap.conf"
AP="${AP:-root@$AP_IP}"
SITE="${SITE:-/etc/r7800-ap-site}"
sudo install -d -m 700 -o root -g root "$SITE"
ssh -o BatchMode=yes "$AP" 'umask 077; d=$(mktemp -d)
	uci -q get wireless.default_radio0.ssid > $d/ssid
	uci -q get wireless.default_radio0.key  > $d/key
	uci -q get system.@system[0].hostname > $d/hostname
	uci -q get system.@system[0].zonename > $d/zonename
	uci -q get system.@system[0].timezone > $d/timezone
	uci -q get network.lan.dns > $d/dns
	for r in radio0 radio1 radio2; do
		band=$(uci -q get wireless.$r.band) || continue
		[ "$(uci -q get wireless.default_$r.macfilter)" = deny ] || continue
		uci -q get wireless.default_$r.maclist > $d/deny_$band
	done
	grep "^root:" /etc/shadow | cut -d: -f2 > $d/root_hash
	cp /etc/dropbear/dropbear_*_host_key $d/
	tar -cz -C $d .; rm -rf $d' | sudo tar -xz -C "$SITE"
sudo chmod -R go-rwx "$SITE"
sudo test -s "$SITE/ssid" && sudo test -s "$SITE/key" ||
	{ echo "Capture failed: no SSID or Wi-Fi key. Don't flash yet." >&2; exit 1; }
echo "Captured into $SITE:"; sudo ls -l "$SITE" | awk 'NR>1{print "  " $NF, "(" $5 " bytes)"}'
