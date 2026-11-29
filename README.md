# sing-box for MikroTik hEX refresh

## Purpose

ARMv5 image: `ghcr.io/estromenko/mikrotik-hex-refresh-singbox:0.1.0`.

## Prerequisites

RouterOS v7 with the Container package installed and at least 64 MiB of free internal storage.

## Quick start

```routeros
/system/device-mode/update container=yes
```

Create the directories below, upload your `config.json` to `flash/configs/singbox/` using WinBox, then run the container commands.

## Commands and parameters

```routeros
/file/add name=flash/tmp type=directory
/file/add name=flash/images type=directory
/file/add name=flash/configs type=directory
/file/add name=flash/configs/singbox type=directory
/interface/veth/add name=singbox address=172.31.0.2/24 gateway=172.31.0.1
/interface/bridge/add name=containers
/ip/address/add address=172.31.0.1/24 interface=containers
/interface/bridge/port/add bridge=containers interface=singbox
/ip/firewall/nat/add chain=srcnat action=masquerade src-address=172.31.0.0/24
/container/config/set registry-url=https://ghcr.io tmpdir=flash/tmp
/container/mounts/add list=singbox-config src=flash/configs/singbox dst=/etc/sing-box
```

```routeros
/container/add remote-image=ghcr.io/estromenko/mikrotik-hex-refresh-singbox:0.1.0 interface=singbox root-dir=flash/images/singbox mountlists=singbox-config name=singbox logging=yes
```

After the image download finishes and `/container/print` shows the container stopped, start it:

```routeros
/container/start singbox
```

## Publishing images

Push to `master` to publish `:master` and `:latest`. To publish a versioned image, tag and push a commit:

```sh
git tag v0.1.0
git push origin v0.1.0
```

This publishes `:v0.1.0`, `:0.1.0`, and `:latest`.
