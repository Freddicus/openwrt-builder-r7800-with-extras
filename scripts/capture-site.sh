#!/bin/sh
# Run BEFORE flashing, from the Pi (as your normal user; uses your SSH key).
# Copies the AP's secrets - SSID, Wi-Fi key, root password hash, SSH host
# keys - into a root-only folder on this machine. Nothing is printed.
set -eu
AP="${AP:-root@192.168.1.2}"
SITE="${SITE:-/etc/shed-ap-site}"
sudo install -d -m 700 -o root -g root "$SITE"
ssh -o BatchMode=yes "$AP" 'umask 077; d=$(mktemp -d)
	uci -q get wireless.default_radio0.ssid > $d/ssid
	uci -q get wireless.default_radio0.key  > $d/key
	grep "^root:" /etc/shadow | cut -d: -f2 > $d/root_hash
	cp /etc/dropbear/dropbear_*_host_key $d/
	tar -cz -C $d .; rm -rf $d' | sudo tar -xz -C "$SITE"
sudo chmod -R go-rwx "$SITE"
echo "Captured into $SITE:"; sudo ls -l "$SITE" | awk 'NR>1{print "  " $NF, "(" $5 " bytes)"}'
