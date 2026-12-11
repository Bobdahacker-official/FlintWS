#define _GNU_SOURCE
#include "paths.h"
#include "route.h"
#include <fcntl.h>
#include <linux/loop.h>
#include <linux/magic.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/vfs.h>
#include <unistd.h>

static int mount_vault(const char *vault, const char *mountpoint)
{
    struct statfs fs;
    if (statfs(mountpoint, &fs) < 0)
        return 1;
    if (fs.f_type == EXT4_SUPER_MAGIC)
        return 0;

    int image = open(vault, O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    struct stat st;
    if (image < 0 || fstat(image, &st) || !S_ISREG(st.st_mode) ||
        st.st_uid != 0 || (st.st_mode & 022) || st.st_size != 16 * 1024 * 1024)
        return 1;

    int controller = open("/dev/loop-control", O_RDWR | O_CLOEXEC);
    if (controller < 0)
        return 1;
    int index = ioctl(controller, LOOP_CTL_GET_FREE);
    if (index < 0)
        return 1;
    char device[64];
    snprintf(device, sizeof(device), "/dev/loop%d", index);
    int loop = open(device, O_RDWR | O_CLOEXEC);
    if (loop < 0)
        return 1;

    struct loop_config config = {
        .fd = (unsigned int)image,
        .info.lo_flags = LO_FLAGS_READ_ONLY | LO_FLAGS_AUTOCLEAR
    };
    if (ioctl(loop, LOOP_CONFIGURE, &config) < 0)
        return 1;
    return mount(device, mountpoint, "ext4",
                 MS_RDONLY | MS_NOSUID | MS_NODEV, "noload") < 0;
}

int main(int argc, char **argv)
{
    char vault[ROUTE_PATH_SIZE], mountpoint[ROUTE_PATH_SIZE];
    if (getuid() != GUEST_UID || geteuid() != 0 || argc != 2 ||
        !read_route("/run/.puzzle/image", vault) || strcmp(argv[1], vault) ||
        !read_route("/run/.puzzle/mountpoint", mountpoint))
        return 1;
    int lock = open("/run/brute-mount.lock", O_CREAT | O_RDONLY | O_CLOEXEC, 0600);
    if (lock < 0 || flock(lock, LOCK_EX) < 0)
        return 1;
    return mount_vault(vault, mountpoint);
}
