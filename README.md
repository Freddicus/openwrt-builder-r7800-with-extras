# OpenWrt image for the Netgear R7800 shed access point

Builds an **OpenWrt 25.12** image for a Netgear R7800 that boots straight into
its job: a wired "dumb" access point on the house LAN, with band steering. No
compiling. It uses OpenWrt's official **Image Builder**, which assembles signed
release packages into a custom image in a few minutes.

> The 2020 version of this repo compiled OpenWrt from source (master) inside
> Docker. That's no longer needed, and its config no longer builds.

## What's in the image

| Change | Why |
|---|---|
| `wpad-mbedtls` instead of `wpad-basic-mbedtls` | WPA3 (SAE) and 802.11k/v roaming hints |
| `usteer`, `luci-app-usteer` | steers clients between the house router and the shed |
| `luci`, `luci-ssl` | web UI over HTTPS |
| `iwinfo` | client counts for the home dashboard |
| no `ppp`, `ppp-mod-pppoe` | no WAN on an AP |

The first-boot script (`files/etc/uci-defaults/90-shed-ap`) applies the
settings in `ap.conf`:
- static IP, gateway and DNS
- DHCP, IPv6 RA, firewall and dnsmasq off
- SSH key-only login
- US channel plan, txpower, 802.11k/v
- usteer settings

## Secrets never go in the image

This repo is public, and so are its build artifacts, so the image contains
**no** Wi-Fi key, root password or SSH host keys. On first boot:
- Wi-Fi is **off**.
- The root password is **random**.
- SSH accepts only the public keys from the `SSH_AUTHORIZED_KEYS` repo variable.

Two scripts move the secrets directly between the old and new firmware, through
a root-only folder on the Pi (`/etc/shed-ap-site`):

```sh
scripts/capture-site.sh   # before flashing: copy SSID, Wi-Fi key, root hash, host keys
scripts/apply-site.sh     # after flashing: push them back and turn Wi-Fi on
```

Restoring the old SSH host keys means anything that already trusts the AP
(for example the dashboard's `wifi-status.sh`) keeps working.

## Building

**GitHub Actions:** every push to `master` (or *Run workflow*) builds the image
and attaches it as the `r7800-shed-ap` artifact, with checksums.
1. Set the repo variable `SSH_AUTHORIZED_KEYS` first: Settings → Secrets and
   variables → Actions → **Variables**.
2. Use a variable, not a secret: public keys aren't secret.

**Locally** (x86_64 Linux with Docker):

```sh
SSH_AUTHORIZED_KEYS="$(cat ~/.ssh/id_ed25519.pub)" ./build.sh   # images in ./out/
```

## Upgrading from 23.05 (one time): a clean install

On ipq806x, 23.05 still used swconfig for the switch; 24.10 and later use DSA.
There's no config migration, so **don't keep settings**:

1. `scripts/capture-site.sh`
2. Copy `openwrt-25.12.6-shed-ipq806x-generic-netgear_r7800-squashfs-sysupgrade.bin`
   to the AP's `/tmp`, then run `sysupgrade -n /tmp/<file>.bin`. The `-n`
   matters: it wipes the old config.
3. Wait about 3 minutes, until `ping 192.168.1.2` answers.
4. `scripts/apply-site.sh`

If the AP doesn't come back at 192.168.1.2, plug a laptop into a LAN port. The
AP has no DHCP, so give the laptop a static IP of 192.168.1.50/24 and open
https://192.168.1.2. Recovery is
[Netgear's TFTP recovery](https://openwrt.org/toh/netgear/r7800) with the
`factory.img`.

Later 25.12.x updates can keep settings: `sysupgrade` without `-n`.

## Changing settings

- **Packages:** edit `packages.txt`. A leading `-` removes a default package.
- **Network or radio:** edit `ap.conf`.
- **OpenWrt version:** change `OPENWRT_VERSION` in the `Dockerfile`.
