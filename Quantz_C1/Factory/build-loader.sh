#!/bin/bash
# Build in a scratch directory. No disk devices or flashers are involved.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=${1:-"$here/../.build/spi"}
mkdir -p "$out"
cd "$out"
out=$PWD
export CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
export SOURCE_DATE_EPOCH=1767225600 KBUILD_BUILD_USER=quantz KBUILD_BUILD_HOST=c1
rkbin=https://raw.githubusercontent.com/rockchip-linux/rkbin/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35
fetch() {
    local file=$1 hash=$2 url=$3
    if [[ ! -s "$file" ]]; then
        curl --fail --location --retry 3 -o "$file.download" "$url"
        mv "$file.download" "$file"
    fi
    printf '%s  %s\n' "$hash" "$file" | sha256sum --check
}
export BL31=$out/rk3588_bl31_v1.56.elf
export ROCKCHIP_TPL=$out/rk3588_ddr_lp4_2112MHz_lp5_2400MHz_v1.24.bin
fetch "$BL31" 2864c2fc36333e03e7e3fe6459225d320d310850b4ac7620d1f3601efb7d4a9b "$rkbin/${BL31##*/}"
fetch "$ROCKCHIP_TPL" 2853a0da7ab895af43d50615af73eccf0694115dd0202483ee1c93c9071a42c3 "$rkbin/${ROCKCHIP_TPL##*/}"
fetch u-boot.tar.gz 03bb43c58d2343ee48dd191e0f181f0108425b179d84519add3a977071c3f654 https://codeload.github.com/u-boot/u-boot/tar.gz/refs/tags/v2026.01
tree=$(mktemp -d "$out/u-boot.XXXXXXXX")
tar xzf u-boot.tar.gz -C "$tree" --strip-components=1
cd "$tree"
cp "$here/loader.dtsi" arch/arm/dts/rk3588-friendlyelec-cm3588-nas-u-boot.dtsi
make cm3588-nas-rk3588_defconfig
scripts/kconfig/merge_config.sh -m .config "$here/c1.config"
make olddefconfig
for option in ENV_REDUNDANT=y ENV_IS_IN_SPI_FLASH=y ENV_SPI_BUS=5 ENV_OFFSET=0xf00000 ENV_OFFSET_REDUND=0xf10000 ENV_SIZE=0x10000 ENV_SECT_SIZE=0x10000 CMD_SAVEENV=y CMD_NVME=y CMD_ROCKUSB=y SPL_SPI_LOAD=y ROCKCHIP_SFC=y; do
    grep -Fx "CONFIG_$option" .config
done
make -j"${JOBS:-3}" PYTHON3="${PYTHON3:-/usr/bin/python3}"
[[ $(fdtget u-boot.dtb / model) == 'Quantz C1' ]]
[[ $(fdtget u-boot.dtb /aliases spi5) == /spi@fe2b0000 ]]
[[ $(fdtget u-boot.dtb /pcie@fe150000 num-lanes) == 4 ]]
[[ $(fdtget u-boot.dtb /spi@fe2b0000/flash@0 compatible) == jedec,spi-nor ]]
[[ $(fdtget -t i u-boot.dtb /regulator-vcc-12v-dcin regulator-min-microvolt) == 15000000 ]]
size=$(stat -c %s u-boot-rockchip-spi.bin)
((size > 0x60000 && size <= 0xf00000))
cp .config "$out/resolved.config"
cp u-boot.dtb "$out/loader.dtb"
cp u-boot-rockchip-spi.bin "$out/Quantz-C1-SPI.bin"
cd "$out"
sha256sum Quantz-C1-SPI.bin loader.dtb resolved.config | tee SHA256SUMS
