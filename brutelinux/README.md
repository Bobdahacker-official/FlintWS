# BruteLinux

BruteLinux is a bootable x86-64 Linux puzzle for QEMU's BIOS and serial
console. To play, put the ISO and launcher together, install
`qemu-system-x86_64` on the host, and run `./run_qemu.sh`. The optional
first argument selects an alternate ISO. Further arguments are passed to
QEMU.

The launcher disables guest networking by default. The guest's writable
filesystem lives in RAM, so each boot starts with a fresh puzzle. The
`shnow` command accepts root-owned challenge scripts from the maze and
the fixed vault mounter. The packaged userspace becomes available
through the full shell after activation.

## Rebuild

The build runs as an ordinary user on x86-64 Debian 13 with Bash, GCC,
glibc development headers, Python 3, OpenSSL, Zstandard, APT, dpkg and
standard shell utilities. It needs access to the Debian trixie mirror
and approximately 2 GB of free workspace. The host dependencies used
for ISO and ext4 assembly are downloaded into a local APT cache and
extracted for the build.

```sh
./build.sh ./brutelinux.iso
```

The first argument is the destination ISO. Set `BRUTE_CACHE` to use an
alternate download and staging directory. Set
`BRUTE_USE_DOWNLOAD_CACHE=1` to rebuild using a complete existing cache.
The script checks the ext4 vault with `e2fsck` and compiles the BruteLinux
C sources with warnings treated as errors. Debian supplies the kernel
and the base binaries. The source tarballs are upstream originals
distributed by Debian.

See [SOLVER.md](SOLVER.md) for the puzzle solution and the in-guest build
commands.

Run the end-to-end serial console tests with `python3 smoke_test.py`
after placing the ISO beside the sources. The tests use the host Python
package `pexpect` and compile all three bundled archives inside QEMU.

## Downloads and screenshots

[Download the ISO and launcher from the BruteLinux release](https://github.com/Bobdahacker-official/FlintWS/releases/tag/brutelinux-v1.0.0).
[View all 52 randomized-edition QEMU screenshots](SCREENSHOTS.md).

![BruteLinux root shell in QEMU](screenshots/48-administrator-identity.png)
