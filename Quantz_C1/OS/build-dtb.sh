#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
kernel=${1:-.build/v7.1}
if [ ! -d "$kernel" ]; then python3 OS/kernel-inputs.py "$kernel"; fi
mkdir -p .build
cpp -nostdinc -I"$kernel/include" -I"$kernel/arch/arm64/boot/dts/rockchip" \
    -undef -D__DTS__ -x assembler-with-cpp OS/quantz-c1.dts >.build/c1.pp
dtc -@ -I dts -O dtb -o .build/quantz-c1.dtb .build/c1.pp
python3 OS/check-dtb.py .build/quantz-c1.dtb
cp .build/quantz-c1.dtb Factory/
