#!/bin/sh
# Run AFTER a clean install, once the AP answers at its address. Pushes the
# settings from capture-site.sh over SSH (on stdin, never in arguments), then
# turns Wi-Fi on. Restoring the old SSH host keys keeps known_hosts valid.
set -eu
. "$(dirname "$0")/../ap.conf"
AP="${AP:-root@$AP_IP}"
SITE="${SITE:-/etc/r7800-ap-site}"
sudo test -s "$SITE/key" || { echo "No captured settings in $SITE" >&2; exit 1; }

# The freshly flashed AP has new, temporary host keys, so skip the
# known_hosts check for this one connection only.
sudo tar -cz -C "$SITE" . | ssh -o BatchMode=yes \
	-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$AP" '
	set -e; umask 077; d=$(mktemp -d); tar -xz -C $d
	# Never turn on an open network: the first-boot script must have
	# configured both radios (they can be detected after it ran).
	n=$(uci show wireless | grep -c "^wireless\.default_radio[0-9]\.encryption=.*sae-mixed") || true
	[ "$n" = 2 ] || { rm -rf $d; echo "Radios not configured ($n of 2); nothing applied" >&2; exit 1; }
	ssid=$(cat $d/ssid); key=$(cat $d/key)
	for i in $(uci show wireless | sed -n "s/^wireless\.\(default_radio[0-9]\)=wifi-iface$/\1/p"); do
		uci set wireless.$i.ssid="$ssid"; uci set wireless.$i.key="$key"
		uci -q delete wireless.$i.disabled || true  # 25.12 also disables the iface
	done
	for r in radio0 radio1 radio2; do
		if uci -q get wireless.$r >/dev/null; then uci set wireless.$r.disabled=0; fi
	done
	for r in radio0 radio1 radio2; do
		band=$(uci -q get wireless.$r.band) || continue
		[ -s $d/deny_$band ] || continue
		uci set wireless.default_$r.macfilter=deny
		uci -q delete wireless.default_$r.maclist || true
		for m in $(cat $d/deny_$band); do uci add_list wireless.default_$r.maclist="$m"; done
	done
	for o in hostname zonename timezone; do
		if [ -s $d/$o ]; then uci set system.@system[0].$o="$(cat $d/$o)"; fi
	done
	if [ -s $d/dns ]; then
		uci -q delete network.lan.dns || true
		for s in $(cat $d/dns); do uci add_list network.lan.dns="$s"; done
	fi
	uci commit
	h=$(cat $d/root_hash)
	[ -n "$h" ] && sed -i "s|^root:[^:]*:|root:$h:|" /etc/shadow
	cp $d/dropbear_*_host_key /etc/dropbear/ && chmod 600 /etc/dropbear/dropbear_*_host_key
	rm -rf $d
	/etc/init.d/system reload
	( sleep 2; /etc/init.d/network reload; wifi reload; /etc/init.d/dropbear restart ) >/dev/null 2>&1 &
	echo "Applied: Wi-Fi on, settings, root password and host keys restored."'
