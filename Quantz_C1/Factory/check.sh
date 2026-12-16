#!/bin/bash
# Run as root on a populated unit, with a reference SSD and a 2.5 Gbps peer.
set -euo pipefail
[[ $(tr -d '\0' < /proc/device-tree/model) == "Quantz C1 Rev A" ]]
[[ $(cat /sys/devices/system/cpu/online) == 0-7 ]]
[[ $(nproc) == 8 ]]
[[ -c /dev/c1-mcu && -c /dev/c1-env0 && -c /dev/c1-env1 ]]
for service in c1-board NetworkManager bluetooth; do systemctl is-active --quiet "$service"; done
for tool in iw bluetoothctl rauc fw_printenv; do command -v "$tool" >/dev/null; done
iw dev |grep -q Interface
bluetoothctl list |grep -q Controller
grep -q 2500 /sys/class/net/e*/speed
grep -q '^4$' /sys/class/nvme/nvme0/device/current_link_width
grep -q '8.0 GT/s' /sys/class/nvme/nvme0/device/current_link_speed
[[ $(grep -lx connected /sys/class/drm/*HDMI*/status|wc -l) -ge 2 ]]
fw_printenv BOOT_ORDER
rauc status
python3 - <<'PY'
import json,time,os
p='/run/c1/status.json'
s=json.load(open(p))
assert time.time()-os.stat(p).st_mtime<8
assert 0<s['watts']<50 and s['controller']['rpm']>250
assert len(s['clusters'])==3 and s['controller']['armed']
assert all(not x.get('error') for x in s['clusters'])
print(s)
PY
