# U-Boot hush. Boot firmware and redundant environment reside in SPI.
# c1_bus and c1_unit select eMMC, removable SD or NVMe.
if test -z "${c1_bus}"; then setenv c1_bus mmc; setenv c1_unit 0; fi
if test "${c1_bus}" = nvme; then pci enum; nvme scan; fi
if test -z "${BOOT_ORDER}"; then setenv BOOT_ORDER "A B"; fi
if test -z "${BOOT_A_LEFT}"; then setenv BOOT_A_LEFT 3; fi
if test -z "${BOOT_B_LEFT}"; then setenv BOOT_B_LEFT 3; fi
for slot in ${BOOT_ORDER}; do
  setenv partition
  if test "${slot}" = A && test ${BOOT_A_LEFT} -gt 0; then
    setexpr BOOT_A_LEFT ${BOOT_A_LEFT} - 1
    setenv partition 2
  fi
  if test "${slot}" = B && test ${BOOT_B_LEFT} -gt 0; then
    setexpr BOOT_B_LEFT ${BOOT_B_LEFT} - 1
    setenv partition 3
  fi
  if test -n "${partition}"; then
    if saveenv && part uuid ${c1_bus} ${c1_unit}:${partition} rootid && part uuid ${c1_bus} ${c1_unit}:4 dataid; then
      setenv bootargs "console=ttyS2,1500000 console=tty1 root=PARTUUID=${rootid} rootwait rw rauc.slot=${slot} c1.data=${dataid}"
      if load ${c1_bus} ${c1_unit}:${partition} ${kernel_addr_r} /boot/Image && load ${c1_bus} ${c1_unit}:${partition} ${fdt_addr_r} /boot/quantz-c1.dtb; then
        booti ${kernel_addr_r} - ${fdt_addr_r}
      fi
    fi
  fi
done
echo Both C1 slots failed. Use the service USB port.
if test "${c1_bus}" = mmc; then rockusb 0 mmc ${c1_unit}; else ums 0 ${c1_bus} ${c1_unit}; fi
