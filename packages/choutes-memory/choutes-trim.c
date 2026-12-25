// SPDX-License-Identifier: GPL-3.0-or-later
// Gives memory that the ChoutesOS desktop no longer uses back to the system. Loaded into the desktop
// shell and the window manager only (see choutes-memory.conf). In those two programs it starts one
// thread that calls malloc_trim every minute; in any other program it does nothing. It takes itself
// out of the environment so that the apps the desktop starts do not load it.
#define _GNU_SOURCE
#include <errno.h>
#include <malloc.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

extern char **environ;

// Takes LD_PRELOAD out of environ by hand: a program may bring its own unsetenv (a shell does), which
// would not touch environ this early.
static void drop_preload(void)
{
    char **out = environ;
    for (char **in = environ; *in; in++)
        if (strncmp(*in, "LD_PRELOAD=", 11) != 0)
            *out++ = *in;
    *out = NULL;
}

static void *trim_loop(void *unused)
{
    (void)unused;
    sleep(20);
    for (;;) {
        malloc_trim(0);
        sleep(60);
    }
    return NULL;
}

static int wanted(const char *name)
{
    return strcmp(name, "plasmashell") == 0 || strcmp(name, "kwin_wayland") == 0
        || strcmp(name, "kwin_x11") == 0;
}

__attribute__((constructor)) static void choutes_trim_start(void)
{
    if (!wanted(program_invocation_short_name))
        return;
    drop_preload();
    pthread_t thread;
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    pthread_attr_setstacksize(&attr, 64 * 1024);
    pthread_create(&thread, &attr, trim_loop, NULL);
    pthread_attr_destroy(&attr);
}
