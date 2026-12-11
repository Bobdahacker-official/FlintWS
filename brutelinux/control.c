#define _GNU_SOURCE
#include "paths.h"
#include "route.h"
#include "password.h"
#include <dlfcn.h>
#include <fcntl.h>
#include <grp.h>
#include <linux/magic.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/vfs.h>
#include <unistd.h>

static int replace_account_file(const char *target, const char *data, mode_t mode)
{
    char pending[] = "/etc/.accounts.XXXXXX";
    int fd = mkstemp(pending);
    if (fd < 0)
        return -1;
    size_t len = strlen(data);
    int status = write(fd, data, len) != (ssize_t)len || fchmod(fd, mode) || fsync(fd);
    if (close(fd) < 0)
        status = 1;
    if (!status && rename(pending, target) == 0)
        return 0;
    unlink(pending);
    return -1;
}

static int verified_vault(void)
{
    struct statfs fs;
    struct stat parent, mountpoint, library;
    char mount[ROUTE_PATH_SIZE], path[ROUTE_PATH_SIZE + sizeof("/libben.so")];
    if (!read_route("/run/.puzzle/mountpoint", mount))
        return 0;
    snprintf(path, sizeof(path), "%s/libben.so", mount);
    if (statfs(mount, &fs) || fs.f_type != EXT4_SUPER_MAGIC ||
        stat("/mnt", &parent) || stat(mount, &mountpoint) ||
        mountpoint.st_dev == parent.st_dev || lstat(path, &library) ||
        !S_ISREG(library.st_mode) || library.st_dev != mountpoint.st_dev ||
        library.st_uid != 0 || (library.st_mode & 022))
        return 0;

    void *handle = dlopen(path, RTLD_NOW | RTLD_LOCAL);
    if (!handle)
        return 0;
    unsigned int (*seal)(void) = (unsigned int (*)(void))dlsym(handle, "ben_catalogue_seal");
    int valid = seal && seal() == SEAL;
    dlclose(handle);
    return valid;
}

static int verified_key(const char *path)
{
    char expected[ROUTE_PATH_SIZE];
    if (!read_route("/run/.puzzle/key", expected) || strcmp(path, expected))
        return 0;
    struct stat info;
    if (lstat(expected, &info) || !S_ISREG(info.st_mode) ||
        info.st_uid != 0 || (info.st_mode & 022))
        return 0;

    FILE *proof = fopen("/run/.puzzle/proof", "r");
    if (!proof)
        return 0;
    char token[50], line[50];
    int valid = fgets(token, sizeof(token), proof) != NULL && strlen(token) == 49;
    fclose(proof);
    if (!valid)
        return 0;

    FILE *key = fopen(expected, "r");
    if (!key)
        return 0;
    for (int i = 0; i < 17 && valid; i++)
        valid = fgets(line, sizeof(line), key) != NULL && !strcmp(line, "#\n");
    valid = valid && fgets(line, sizeof(line), key) != NULL &&
            !strcmp(line, token) && fgetc(key) == EOF && !ferror(key);
    fclose(key);
    return valid;
}

static int administrator(const char *key)
{
    if (!verified_key(key))
        return 0;
    int lock = open("/run/brute-activate.lock", O_CREAT | O_RDONLY | O_CLOEXEC, 0600);
    if (lock < 0 || flock(lock, LOCK_EX) < 0)
        return 1;
    if (!verified_vault())
        return 0;
    if (setgroups(0, NULL) || setresgid(0, 0, 0) || setresuid(0, 0, 0))
        return 1;

    if (replace_account_file("/etc/shadow", "root:" ROOT_HASH ":20000:0:99999:7:::\n"
                                           "guest:!:20000:0:99999:7:::\n", 0600) ||
        replace_account_file("/etc/passwd", "root:x:0:0:root:/root:/bin/sh\n"
                                           "guest:x:1000:1000:guest:/home/guest:/bin/sh\n", 0644))
        return 1;

    char *const environment[] = {
        "PATH=/usr/sbin:/usr/bin:/sbin:/bin", "HOME=/root",
        "USER=root", "LOGNAME=root", "SHELL=/bin/sh", "TERM=vt100",
        "PS1=# ", NULL
    };
    char *const shell[] = {"/bin/sh", "-i", NULL};
    sigset_t signals;
    sigemptyset(&signals);
    if (sigprocmask(SIG_SETMASK, &signals, NULL) || chdir("/root"))
        return 1;
    execve(shell[0], shell, environment);
    return 1;
}

int main(int argc, char **argv)
{
    if (getuid() != GUEST_UID || geteuid() != 0)
        return 1;
    if (argc == 3 && !strcmp(argv[1], "activate"))
        return administrator(argv[2]);
    if (argc != 2)
        return 1;
    if (!strcmp(argv[1], "reboot")) {
        sync();
        return reboot(RB_AUTOBOOT) < 0;
    }
    if (!strcmp(argv[1], "shutdown")) {
        sync();
        return reboot(RB_POWER_OFF) < 0;
    }
    return 1;
}
