# OpenWrt access point image for the Netgear R7800

Builds an **OpenWrt 25.12** image that turns a Netgear R7800 into a wired
"dumb" access point with band steering. Nothing is compiled: OpenWrt's official
[Image Builder](https://openwrt.org/docs/guide-user/additional-software/imagebuilder)
assembles release packages into a custom image in a few minutes.

It's tuned for one particular setup, so fork it and edit to taste.

> **Build your own image; don't flash someone else's artifact.** Every image
> trusts the SSH keys of whoever built it.

## What's in the image

| Change | Why |
|---|---|
| `wpad-mbedtls` instead of `wpad-basic-mbedtls` | full 802.11k/v roaming support, with WPA3 |
| `usteer`, `luci-app-usteer` | steers clients between this AP and the main router |
| `luci`, `luci-ssl` | web UI over HTTPS |
| `iwinfo` | radio and client info on the command line |
| no `ppp`, `ppp-mod-pppoe` | an AP has no WAN |

On first boot, `files/etc/uci-defaults/90-ap-setup` applies `ap.conf`: static
IP, radio channels, 802.11k/v and steering. It also turns off DHCP and the
firewall, and allows SSH by key only.

## Build

**With GitHub Actions:**
1. Fork the repo and edit `ap.conf`.
2. Add a repository **variable** (not a secret) named `SSH_AUTHORIZED_KEYS`
   holding your public key: Settings → Secrets and variables → Actions →
   Variables.
3. Push to `main`, or run the *Build image* workflow by hand. The image is
   the run's `r7800-ap` artifact, kept for 30 days.

Pull requests only check that the image builds; they don't produce one.

**Locally**, on x86_64 Linux with Docker:

```sh
SSH_AUTHORIZED_KEYS="$(cat ~/.ssh/id_ed25519.pub)" ./build.sh   # images in ./out/
```

## Secrets stay out of the image

Until you finish setup, Wi-Fi is **off**, the root password is **random**, and
only your SSH key gets in.

To replace an OpenWrt install that's already running as an AP, two scripts
carry its private settings across through a root-only folder on your computer
(`/etc/r7800-ap-site`): network name and key, root password, SSH host keys,
hostname, time zone, DNS servers and MAC deny lists.

For a brand-new AP, log in with `ssh root@192.168.1.2`, run `passwd`, then set
the network name and key and enable the radios in the web UI.

## Install

**Clean install.** Required when coming from 23.05 or earlier, because the
switch setup changed and old settings can't carry over:

```sh
scripts/capture-site.sh
scp -O out/*-sysupgrade.bin root@192.168.1.2:/tmp/ap.bin
ssh root@192.168.1.2 sysupgrade -n /tmp/ap.bin    # -n wipes the old settings
# wait about 2 minutes, until it answers ping
scripts/apply-site.sh
```

OpenWrt doesn't officially support going straight from 23.05 to 25.12. A clean
install from 23.05.6 to 25.12.6 has worked, but have a recovery plan.

**Later 25.12.x updates** can keep settings: run `sysupgrade` without `-n` and
skip both scripts.

**If it doesn't come back**, connect a computer to a LAN port with the static
IP 192.168.1.50/24 and try `ssh root@192.168.1.2`. Failing that, use
[Netgear's TFTP recovery](https://openwrt.org/toh/netgear/r7800) with the
`factory.img`.

## Change things

- **Network, radios:** `ap.conf`
- **Packages:** `packages.txt` (a leading `-` removes a default package)
- **OpenWrt version:** `OPENWRT_VERSION` in the `Dockerfile`, or the
  `openwrt_version` box when you run the workflow by hand
