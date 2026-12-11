#ifndef BRUTE_ROUTE_H
#define BRUTE_ROUTE_H

#include <stdio.h>
#include <string.h>

#define ROUTE_PATH_SIZE 512

static int read_route(const char *file, char path[ROUTE_PATH_SIZE])
{
    FILE *stream = fopen(file, "r");
    if (!stream)
        return 0;
    int valid = fgets(path, ROUTE_PATH_SIZE, stream) != NULL && path[0] == '/';
    char *end = valid ? strchr(path, '\n') : NULL;
    if (end)
        *end = '\0';
    fclose(stream);
    return end != NULL;
}
#endif
