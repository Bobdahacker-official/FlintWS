"""Exercise the BIOS/serial ISO with QEMU and pexpect."""
from pathlib import Path
import re
import shlex
import sys

import pexpect

here = Path(__file__).resolve().parent
iso = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else here / "brutelinux.iso"
vault = "/usr/share/Argos/Catalogue/2004/vault.img"
mounter = "/sbin/secret/Greggs/SteakBake/mounter"
script = "/dddoope/lUnux/Walmart/Target/711/RootMaker.sh"
key = "/ddev/Asda/Asda/RootLinuxxxMe/Linux/Ben.root"
mount = f"shnow {mounter} --args {vault}"
activate = f"shnow {script} --args {key}"


def require(actual, expected):
    if actual != expected:
        raise AssertionError(f"Expected {expected!r}, got {actual!r}")


def console():
    return pexpect.spawn(str(here / "run_qemu.sh"), [str(iso)], encoding="utf-8", timeout=60)


def guest(child, line, prompt="> "):
    child.sendline(line)
    child.expect_exact(prompt)
    echoed, _, output = child.before.replace("\r", "").partition("\n")
    require(echoed, line)
    return output


def run_batch(child, commands, label):
    line = "/bin/sh -ec " + shlex.quote(commands) + " > /tmp/build.log 2>&1"
    child.sendline(line + "; printf '\\nBRUTE_TEST_EXIT_%s\\n' \"$?\"")
    child.expect(r"\r+\nBRUTE_TEST_EXIT_(\d+)\r+\n", timeout=600)
    status = child.match.group(1)
    child.expect_exact("# ")
    if status != "0":
        raise AssertionError(f"{label} failed:\n" + guest(child, "tail -80 /tmp/build.log", "# "))
    return guest(child, "grep -in 'warning:' /tmp/build.log || :", "# ")


with console() as child:
    child.expect_exact("> ")
    require(child.before, "")
    require(guest(child, "help"), "absolute\nshnow\nhelp\nclear\nreboot\nshutdown\n")
    require(guest(child, "clear"), "\x1b[2J\x1b[H")
    require(guest(child, "whoami"), "unknown command\n")
    require(guest(child, "absolute /ddev/../etc"), "error\n")
    require(guest(child, "absolute /ddev/*"), "error\n")
    require(guest(child, "absolute etc/passwd"), "error\n")
    require(guest(child, "absolute /dev/zero"), "error\n")
    require(guest(child, f"absolute {key}"), "#\n" * 10)
    require(guest(child, "absolute /proc/self/status").splitlines()[-2:],
            ["Uid:\t1000\t1000\t1000\t1000", "Gid:\t1000\t1000\t1000\t1000"])
    require(guest(child, "shnow /bin/sh --args /etc/passwd"), "error\n")
    for control in ("c", "\\", "z"):
        child.sendcontrol(control)
        child.expect_exact({"c": "^C", "\\": "^\\", "z": "^Z"}[control])
        require(guest(child, "help"), "absolute\nshnow\nhelp\nclear\nreboot\nshutdown\n")

    require(guest(child, activate), "")
    require(guest(child, mount.replace(vault, "/etc/passwd")), "error\n")
    require(guest(child, mount), "")
    require(guest(child, mount), "")
    require(guest(child, "absolute /mnt/aisle9"), "libben.so\nlost+found\n")
    require(guest(child, activate.replace(key, "/etc/passwd")), "")
    require(guest(child, activate, "# "), "")
    require(guest(child, "id -u; id -g", "# "), "0\n0\n")
    require(guest(child, "grep '^guest:' /etc/passwd", "# "),
            "guest:x:1000:1000:guest:/home/guest:/bin/sh\n")

    checks = """
set -e
for tool in gcc make tar xz gzip cat pkg-config; do command -v "$tool"; done
for tool in sudo su doas apk apt apt-get pacman dpkg; do
    if command -v "$tool"; then exit 1; fi
done
count=$(find /ddev /dddoope /opt /usr/local /srv /var/spool -type d | wc -l)
test "$count" -ge 506
count=$(find /ddev /dddoope /opt /usr/local /srv /var/spool -type f \\
    \\( -name RootMaker.sh -o -name '*.root' \\) | wc -l)
test "$count" -ge 32
printf '#include <linux/types.h>\\n#include <stdio.h>\\nint main(void) { puts("gcc OK"); }\\n' > /tmp/check.c
gcc -Wall -Wextra -Werror /tmp/check.c -o /tmp/check
test "$(/tmp/check)" = "gcc OK"
"""
    require(run_batch(child, checks, "guest tools and maze"), "")
    commands = re.findall(r"```sh\n(.*?)```", (here / "SOLVER.md").read_text(), re.S)
    require(len(commands), 3)
    commands[0] = commands[0].replace("./dwm -v", "test -x dwm\n./dwm -v || test \"$?\" = 1")
    for label, block in zip(("dwm", "wpa_supplicant", "mpg123"), commands):
        warnings = run_batch(child, block, label)
        if warnings:
            raise AssertionError(f"{label} build warnings:\n{warnings}")
        print(f"Built {label} inside the VM", flush=True)

    password_check = """
cat > /tmp/check-password.c <<'C'
#include <crypt.h>
#include <shadow.h>
#include <string.h>
int main(void)
{
    const struct spwd *root = getspnam("root");
    if (!root)
        return 1;
    const char *calculated = crypt("root", root->sp_pwdp);
    return !calculated || strcmp(calculated, root->sp_pwdp) != 0;
}
C
gcc -Wall -Wextra -Werror /tmp/check-password.c -lcrypt -o /tmp/check-password
/tmp/check-password
"""
    require(run_batch(child, password_check, "root password"), "")

with console() as child:
    child.expect_exact("> ")
    require(child.before, "")
    require(guest(child, "reboot"), "")
    child.sendline("shutdown")
    child.expect(pexpect.EOF)
    child.close()
    require(child.exitstatus, 0)

print("QEMU boot, restricted shell, activation, root password, builds, reboot and shutdown passed.")
