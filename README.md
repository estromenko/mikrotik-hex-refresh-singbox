# sing-box for MikroTik hEX refresh

## Purpose

ARMv5 image: `ghcr.io/estromenko/mikrotik-hex-refresh-singbox:0.1.3`.

## Prerequisites

RouterOS v7.25.2 or later with the Container package installed and at least 100 MiB of free internal storage.

## Quick start

```routeros
/system/device-mode/update container=yes
```

Confirm the change with the reset/mode button or a power cycle within five minutes. RouterOS will reboot.

Create `config.json` for one VLESS/REALITY node. Replace the placeholders with that node's values; `server` must be its address, not a selector name.

```json
{
  "log": {
    "level": "info"
  },
  "inbounds": [
    {
      "type": "mixed",
      "tag": "mixed-in",
      "listen": "172.31.0.2",
      "listen_port": 2412
    }
  ],
  "outbounds": [
    {
      "type": "vless",
      "tag": "proxy",
      "server": "SERVER_ADDRESS",
      "server_port": 443,
      "uuid": "UUID",
      "flow": "xtls-rprx-vision",
      "tls": {
        "enabled": true,
        "server_name": "SERVER_NAME",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        },
        "reality": {
          "enabled": true,
          "public_key": "REALITY_PUBLIC_KEY",
          "short_id": "REALITY_SHORT_ID"
        }
      }
    }
  ],
  "route": {
    "final": "proxy"
  }
}
```

Set `server_port` to the node's port and `fingerprint` to its `fp` value; keep `chrome` if `fp` is omitted. Remove `flow` or `short_id` if they are not present in the node. Upload `config.json` to `flash/configs/singbox/` using WinBox, then run the container commands below.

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
/container/add remote-image=ghcr.io/estromenko/mikrotik-hex-refresh-singbox:0.1.3 interface=singbox root-dir=flash/images/singbox mountlists=singbox-config name=singbox start-on-boot=yes logging=yes
```

After the image download finishes and `/container/print` shows the container stopped, start it:

```routeros
/container/start singbox
```

### Proxy LAN web traffic through sing-box

These rules proxy TCP ports 80 and 443 for all clients in the `LAN` interface list. Other ports and UDP traffic use the router's normal route.

```routeros
/ip/firewall/address-list/add list=singbox-bypass address=10.0.0.0/8
/ip/firewall/address-list/add list=singbox-bypass address=172.16.0.0/12
/ip/firewall/address-list/add list=singbox-bypass address=192.168.0.0/16
/ip/firewall/address-list/add list=singbox-bypass address=100.64.0.0/10
/ip/firewall/address-list/add list=singbox-bypass address=169.254.0.0/16
/ip/socksify/add name=singbox disabled=no port=952 socks5-server=172.31.0.2 socks5-port=2412
/ip/firewall/filter/add chain=input action=accept in-interface-list=LAN protocol=tcp dst-port=952 comment=singbox-socksify
/ip/firewall/nat/add chain=dstnat action=socksify in-interface-list=LAN protocol=tcp dst-port=80,443 dst-address-type=unicast dst-address-list=!singbox-bypass socksify-service=singbox comment=singbox-socksify
```

Place the input accept rule before any input drop rule that matches LAN traffic. If your LAN interface list has a different name, replace `LAN` in the filter and NAT rules.

## Publishing images

Push to `master` to publish `:master` and `:latest`. To publish a versioned image, tag and push a commit:

```sh
git tag v0.1.3
git push origin v0.1.3
```

This publishes `:v0.1.3`, `:0.1.3`, and `:latest`.
