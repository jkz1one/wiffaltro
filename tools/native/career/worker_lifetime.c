#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include "worker_lifetime.h"
#include "record_lease.h"
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdatomic.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static atomic_bool stopping;
static int pinned_root = -1;
static pthread_t monitor;

static void *watch_parent(void *unused) {
    (void)unused;
    while (!atomic_load(&stopping)) {
        if (!wiff_career_lease_parent_alive(pinned_root)) _exit(3);
        struct timespec left = {.tv_nsec = 250000000};
        while (nanosleep(&left, &left) && errno == EINTR) {}
    }
    return NULL;
}

int wiff_career_worker_watch(int root) {
    if (!wiff_career_lease_parent_alive(root)) return 0;
    if (pinned_root >= 0) {
        struct stat first, now;
        return fstat(pinned_root,&first) == 0 && fstat(root,&now) == 0 &&
            first.st_dev == now.st_dev && first.st_ino == now.st_ino;
    }
    /* An admitted worker keeps only the directory descriptor, never the
       writer sentinel. Independent checks must not touch the game thread. */
    pinned_root = fcntl(root,F_DUPFD_CLOEXEC,3);
    if (pinned_root < 0) return 0;
    atomic_store(&stopping,0);
    if (pthread_create(&monitor,NULL,watch_parent,NULL)) {
        close(pinned_root);
        pinned_root = -1;
        return 0;
    }
    return 1;
}

void wiff_career_worker_unwatch(void) {
    if (pinned_root < 0) return;
    atomic_store(&stopping,1);
    pthread_join(monitor,NULL);
    close(pinned_root);
    pinned_root = -1;
}
