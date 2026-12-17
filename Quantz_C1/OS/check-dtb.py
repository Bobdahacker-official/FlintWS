"""Assert compiled silicon topology, including controller/PHY isolation."""

import subprocess as sp
import sys

dtb = sys.argv[1]


def get(path, prop, fmt="s"):
    return sp.check_output(["fdtget", "-t", fmt, dtb, path, prop], text=True).strip()


def node(label):
    return get("/__symbols__", label)


def check(label, prop, expected, fmt="s"):
    actual = get(node(label), prop, fmt)
    assert actual == expected, (label, prop, actual, expected)


check("vcc_12v_dcin", "regulator-min-microvolt", "15000000", "i")
check("vcc_12v_dcin", "regulator-max-microvolt", "15000000", "i")
for label in (
    "pcie3x4",
    "pcie2x1l0",
    "pcie2x1l2",
    "hdmi0",
    "hdmi1",
    "sdmmc",
    "usb_host0_xhci",
    "usb_host1_xhci",
    "usb_host2_xhci",
    "usb_host0_ehci",
):
    check(label, "status", "okay")
check("vcc_12v_dcin", "regulator-min-microvolt", "15000000", "i")
check("vcc_12v_dcin", "regulator-max-microvolt", "15000000", "i")
for label in ("pcie3x2", "pcie2x1l1", "hdmi_receiver"):
    check(label, "status", "disabled")
for ctrl, phy in [
    ("pcie3x4", "pcie30phy"),
    ("pcie2x1l0", "combphy1_ps"),
    ("pcie2x1l2", "combphy0_ps"),
]:
    assert get(node(ctrl), "phys", "u").split()[0] == get(
        node(phy), "phandle", "u"
    ), ctrl
check("pcie30phy", "data-lanes", "1 1 1 1", "u")
check("pcie3x4", "num-lanes", "4", "u")
check("sfc", "status", "okay")
for i in range(2):
    addr = 0xF00000 + i * 65536
    assert (
        get(node("sfc") + f"/flash@0/partitions/partition@{addr:x}", "reg", "u")
        == f"{addr} 65536"
    )
for n in range(8):
    assert get(node(f"cpu_l{n}" if n < 4 else f"cpu_b{n-4}"), "device_type") == "cpu"
print("C1 DTB • 8 CPUs, dedicated NVMe x4, radio and LAN PHYs, 2 HDMI outputs, USB, SD")
