#define _GNU_SOURCE
#include "paths.h"
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static bool absolute_path(const char *path)
{
    if (path == NULL || *path != '/' || strpbrk(path, "*?[]"))
        return false;
    for (const char *p = path; *p;) {
        p += strspn(p, "/");
        size_t len = strcspn(p, "/");
        if (len == 2 && !memcmp(p, "..", 2))
            return false;
        p += len;
    }
    return true;
}

static int show(const char *path)
{
    if (!absolute_path(path))
        return -1;

    int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    struct stat st;
    if (fd < 0)
        return -1;
    if (fstat(fd, &st) < 0) {
        close(fd);
        return -1;
    }
    if (S_ISDIR(st.st_mode)) {
        struct dirent **entries;
        int count = scandirat(fd, ".", &entries, NULL, alphasort);
        close(fd);
        if (count < 0)
            return -1;
        for (int i = 0; i < count; i++) {
            const char *name = entries[i]->d_name;
            if (strcmp(name, ".") && strcmp(name, ".."))
                puts(name);
            free(entries[i]);
        }
        free(entries);
        return 0;
    }
    if (!S_ISREG(st.st_mode)) {
        close(fd);
        return -1;
    }
    FILE *file = fdopen(fd, "r");
    if (file == NULL) {
        close(fd);
        return -1;
    }
    unsigned lines = 0;
    int ch;
    while (lines < 10 && (ch = fgetc(file)) != EOF) {
        putchar(ch);
        if (ch == '\n')
            lines++;
    }
    int status = ferror(file) ? -1 : 0;
    fclose(file);
    return status;
}

static bool puzzle_executable(const char *path)
{
    static const char *const roots[] = {
        "/ddev/", "/dddoope/", "/opt/", "/usr/local/", "/srv/", "/var/spool/"
    };
    struct stat st;
    if (stat(path, &st) || !S_ISREG(st.st_mode) ||
        st.st_uid != 0 || (st.st_mode & 022) || access(path, X_OK))
        return false;
    for (size_t i = 0; i < sizeof(roots) / sizeof(roots[0]); i++)
        if (!strncmp(path, roots[i], strlen(roots[i])))
            return true;
    return false;
}

static int run(const char *path, const char *argument)
{
    pid_t child = fork();
    if (child == 0) {
        execl(path, path, argument, (char *)NULL);
        _exit(126);
    }
    if (child < 0)
        return -1;
    int status;
    while (waitpid(child, &status, 0) < 0)
        if (errno != EINTR)
            return -1;
    return WIFEXITED(status) && WEXITSTATUS(status) == 0 ? 0 : -1;
}

static int compare_names(const void *left, const void *right)
{
    const char *const *a = left, *const *b = right;
    return strcmp(*a, *b);
}

int main(void)
{
    char inspect[6], execute[6];
    FILE *verbs = fdopen(3, "r");
    if (!verbs)
        return 1;
    int loaded = fscanf(verbs, "%5[a-z] %5[a-z]", inspect, execute);
    fclose(verbs);
    if (loaded != 2 || strlen(inspect) != 5 || strlen(execute) != 5)
        return 1;
    const char *names[] = {inspect, execute, "help", "clear", "reboot", "shutdown"};
    qsort(names, sizeof(names) / sizeof(names[0]), sizeof(names[0]), compare_names);

    sigset_t blocked;
    sigemptyset(&blocked);
    sigaddset(&blocked, SIGINT);
    sigaddset(&blocked, SIGQUIT);
    sigaddset(&blocked, SIGTSTP);
    if (sigprocmask(SIG_BLOCK, &blocked, NULL) < 0)
        return 1;

    char line[4096];
    for (;;) {
        fputs("> ", stdout);
        fflush(stdout);
        if (fgets(line, sizeof(line), stdin) == NULL)
            return 0;
        if (strchr(line, '\n') == NULL && !feof(stdin)) {
            int ch;
            while ((ch = getchar()) != '\n' && ch != EOF)
                ;
            puts("unknown command");
            continue;
        }
        char *words[5];
        char *context;
        size_t count = 0;
        for (char *word = strtok_r(line, " \t\r\n", &context);
             word && count < 5; word = strtok_r(NULL, " \t\r\n", &context))
            words[count++] = word;
        if (!count)
            continue;
        const char *cmd = words[0];
        if (count == 1 && !strcmp(cmd, "help")) {
            for (size_t i = 0; i < sizeof(names) / sizeof(names[0]); i++)
                puts(names[i]);
        } else if (count == 1 && !strcmp(cmd, "clear"))
            fputs("\033[2J\033[H", stdout);
        else if (count == 1 && (!strcmp(cmd, "reboot") || !strcmp(cmd, "shutdown"))) {
            if (run(CONTROL, cmd) < 0)
                puts("error");
        } else if (!strcmp(cmd, inspect)) {
            if (count != 2 || show(words[1]) < 0)
                puts("error");
        } else if (!strcmp(cmd, execute)) {
            char *resolved = NULL;
            if (count != 4 || strcmp(words[2], "--args") ||
                !absolute_path(words[1]) || !absolute_path(words[3]) ||
                (resolved = realpath(words[1], NULL)) == NULL ||
                !puzzle_executable(resolved) || run(resolved, words[3]) < 0)
                puts("error");
            free(resolved);
        } else {
            puts("unknown command");
        }
    }
}
