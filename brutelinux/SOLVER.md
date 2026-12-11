# BruteLinux solver

Run `./run_qemu.sh` from the directory containing `brutelinux.iso`. The
launcher uses QEMU's x86-64 BIOS and a serial console in your terminal. The
first guest output is `> `. The ISO boots a RAM-backed system. Rebooting
resets the puzzle, account changes, and any builds stored in the guest.

## Finding the pieces

At the restricted prompt, `absolute /` lists the top-level directories.
Use one `absolute` command per directory level to descend to an item. For
example, start at `/usr/share`, then list `/usr/share/Argos`,
`/usr/share/Argos/Catalogue`, and `/usr/share/Argos/Catalogue/2004`.
The executable is under the `/sbin/secret` branch. The real script and
key are respectively under `/dddoope/lUnux` and `/ddev/Asda`. The exact
paths are in the commands below.

Enter the mount command first, then pass the key to the activation
script. The intermediate listing is optional. Its output includes
`libben.so`.

```text
shnow /sbin/secret/Greggs/SteakBake/mounter --args /usr/share/Argos/Catalogue/2004/vault.img
absolute /mnt/aisle9
shnow /dddoope/lUnux/Walmart/Target/711/RootMaker.sh --args /ddev/Asda/Asda/RootLinuxxxMe/Linux/Ben.root
```

The last command opens a root shell with a `# ` prompt. Run `id` to
verify UID 0 and `grep '^guest:' /etc/passwd` to verify the change to
`/bin/sh`. The root password is `root`.

## Build the bundled upstream sources

Use the root shell for these commands. The directories in each `tar`
command are the exact in-guest locations of the archives. The examples
build under `/root/build` and leave the source trees available for
inspection.

### dwm 6.5

```sh
mkdir -p /root/build
cd /root/build
tar -xzf /opt/Lidl/Overflow/Greggs/Target/711/Stocktake/Aldi/dwm_6.5.orig.tar.gz
cd dwm-6.5
make -j2
./dwm -v
```

`dwm -v` prints the version and returns status 1 in upstream dwm 6.5.
Running the window manager requires an X server.

### wpa_supplicant 2.10

This configuration builds the Linux nl80211 backend, control interface,
and command-line client. The edit keeps the old scan entry alive until
its references have been updated, avoiding GCC's use-after-free warning.
A Wi-Fi interface is required for association.

```sh
cd /root/build
tar -xJf /usr/local/Asda/Returns/Walmart/Tesco/Argos/ColdShelf/Lidl/wpa_2.10.orig.tar.xz
cd wpa-2.10/wpa_supplicant
sed -i 's/nbss = os_realloc(bss, sizeof(\*bss)/nbss = os_malloc(sizeof(*bss)/' bss.c
sed -i -e '/wpa_bss_update_pending_connect(wpa_s, bss, nbss);/a\            *nbss = *bss;' -e '/wpa_bss_update_pending_connect(wpa_s, bss, nbss);/a\            os_free(bss);' bss.c
cat > .config <<'CONFIG'
CONFIG_DRIVER_NL80211=y
CONFIG_LIBNL32=y
CONFIG_CTRL_IFACE=y
CONFIG_BACKEND=file
CONFIG_TLS=internal
CONFIG_CRYPTO=internal
CONFIG_INTERNAL_LIBTOMMATH=y
CONFIG
make -j2
./wpa_supplicant -v
./wpa_cli -v
```

### mpg123 1.32.10

Build the audio decoder with its dummy playback module. WAV output
through `mpg123 -w output.wav input.mp3` works without a sound device.

```sh
cd /root/build
tar -xJf /var/spool/Greggs/Dispatch/Poundland/Target/Aldi/711/Argos/mpg123_1.32.10.orig.tar.xz
cd mpg123-1.32.10
./configure --with-audio=dummy --disable-shared
make -j2
./src/mpg123 --version
./src/mpg123 -q -w /tmp/sweep.wav src/tests/sweep.mp3
```
