#!/bin/sh
# Run AFTER flashing, once the AP answers at its address. Pushes the secrets
# from capture-site.sh over SSH (on stdin, never in arguments), then turns
# Wi-Fi on. Restoring the old host keys means existing known_hosts entries
# (e.g. the dashboard's wifi-status.sh) keep working.
set -eu
AP="${AP:-root@192.168.1.2}"
SITE="${SITE:-/etc/shed-ap-site}"
sudo test -s "$SITE/key" || { echo "No captured settings in $SITE" >&2; exit 1; }

# The freshly flashed AP has new, temporary host keys, so skip the
# known_hosts check for this one connection only.
sudo tar -cz -C "$SITE" . | ssh -o BatchMode=yes \
	-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$AP" '
	set -e; umask 077; d=$(mktemp -d); tar -xz -C $d
	ssid=$(cat $d/ssid); key=$(cat $d/key)
	for i in $(uci show wireless | sed -n "s/^wireless\.\(default_radio[0-9]\)=wifi-iface$/\1/p"); do
		uci set wireless.$i.ssid="$ssid"; uci set wireless.$i.key="$key"
	done
	for r in radio0 radio1 radio2; do
		uci -q get wireless.$r >/dev/null && uci set wireless.$r.disabled=0
	done
	uci commit wireless
	h=$(cat $d/root_hash)
	[ -n "$h" ] && sed -i "s|^root:[^:]*:|root:$h:|" /etc/shadow
	cp $d/dropbear_*_host_key /etc/dropbear/ && chmod 600 /etc/dropbear/dropbear_*_host_key
	rm -rf $d
	wifi reload
	( sleep 2; /etc/init.d/dropbear restart ) >/dev/null 2>&1 &
	echo "Applied: Wi-Fi on, root password and host keys restored."'
