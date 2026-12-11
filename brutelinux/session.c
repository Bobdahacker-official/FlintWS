#define _GNU_SOURCE
#include "paths.h"
#include <errno.h>
#include <fcntl.h>
#include <grp.h>
#include <pwd.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>

static void guest_session(void)
{
    struct passwd *guest = getpwnam("guest");
    if (!guest || guest->pw_uid != GUEST_UID || guest->pw_gid != GUEST_GID)
        _exit(1);

    if (setsid() < 0)
        _exit(1);
    int tty = open("/dev/ttyS0", O_RDWR | O_NOCTTY);
    if (tty < 0 || ioctl(tty, TIOCSCTTY, 0) < 0)
        _exit(1);
    for (int fd = 0; fd < 3; fd++)
        if (dup2(tty, fd) < 0)
            _exit(1);
    if (tty > 2)
        close(tty);

    if (!strcmp(guest->pw_shell, "/bin/sh6")) {
        int verbs = open("/run/.puzzle/verbs", O_RDONLY);
        if (verbs < 0 || dup2(verbs, 3) < 0)
            _exit(1);
        if (verbs != 3)
            close(verbs);
    }

    if (setgroups(0, NULL) || setgid(GUEST_GID) || setuid(GUEST_UID) ||
        chdir(guest->pw_dir))
        _exit(1);

    char *const argv[] = {guest->pw_shell, NULL};
    if (clearenv() || setenv("PATH", "/usr/sbin:/usr/bin:/sbin:/bin", 1) ||
        setenv("HOME", guest->pw_dir, 1) || setenv("SHELL", guest->pw_shell, 1) ||
        setenv("USER", "guest", 1) || setenv("LOGNAME", "guest", 1) ||
        setenv("TERM", "vt100", 1) || setenv("PS1", "$ ", 1))
        _exit(1);
    execv(guest->pw_shell, argv);
    _exit(1);
}

int main(void)
{
    for (;;) {
        pid_t session = fork();
        if (session == 0)
            guest_session();
        if (session < 0) {
            sleep(1);
            continue;
        }
        int status = 0;
        for (;;) {
            pid_t child = waitpid(-1, &status, 0);
            if (child == session || (child < 0 && errno != EINTR))
                break;
        }
        if (!WIFEXITED(status) || WEXITSTATUS(status))
            sleep(1);
    }
}
