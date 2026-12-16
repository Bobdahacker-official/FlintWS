#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p deps
fetch() {
    local name=$1 project=$2 release=$3 commit=$4
    if [[ ! -d deps/$name/.git ]]; then
        git clone --depth 1 --branch "$release" "https://github.com/$project.git" "deps/$name"
    fi
    [[ $(git -C "deps/$name" rev-parse HEAD) == "$commit" ]] || { echo "Revision mismatch for $name" >&2; exit 1; }
}
fetch freertos FreeRTOS/FreeRTOS-Kernel V11.2.0 0adc196d4bd52a2d91102b525b0aafc1e14a2386
fetch tinyusb hathach/tinyusb 0.18.0 86ad6e56c1700e85f1c5678607a762cfe3aa2f47
fetch h7 STMicroelectronics/cmsis-device-h7 v1.10.5 e4d57d6edc39f35aced298732829fc2a5e6a8a71
fetch cmsis ARM-software/CMSIS_5 5.9.0 2b7495b8535bdcb306dac29b9ded4cfb679d7e5c
