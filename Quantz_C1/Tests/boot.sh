#!/bin/bash
# Exercise the actual hush decision script with stubbed media and NOR commands.
set -e
cd "$(dirname "$0")/.."
setenv(){ local k=$1; shift; printf -v "$k" '%s' "$*"; }
setexpr(){ printf -v "$1" '%d' "$(($2 - $4))"; }
saveenv(){ [[ $scenario != badenv ]]; }
part(){ printf -v "$4" '%s' "guid-$3"; }
load(){ [[ $scenario != badA || $2 != 0:2 ]]; }
booti(){ echo "$slot-$BOOT_A_LEFT-$BOOT_B_LEFT"; exit 0; }
rockusb(){ echo recovery; exit 0; }
trial(){
 local scenario=$1 BOOT_A_LEFT=$2 BOOT_B_LEFT=$3 BOOT_ORDER=$4
 local result
 result=$(source OS/boot.cmd |tail -1)
 [[ $result == "$5" ]] || { echo "Expected $5 got $result"; exit 1; }
}
trial normal '' '' '' A-2-3
trial failed 0 3 'A B' B-0-2
trial retry 3 1 'B A' B-3-0
trial badA 3 3 'A B' B-2-2
trial badenv 3 3 'A B' recovery
trial exhausted 0 0 'B A' recovery
echo 'Boot selection, missing kernel, failed save and exhaustion passed.'
