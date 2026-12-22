#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include "record_lease.h"
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

static const char sentinel[] = "career-writer.lease";
static int writer_fd = -1;
static pid_t writer_pid;

static int private_root(int root) {
    struct stat st;
    return fstat(root, &st) == 0 && S_ISDIR(st.st_mode) &&
        st.st_uid == geteuid() && (st.st_mode & 07777) == 0700;
}

static int private_sentinel(const struct stat *st) {
    return S_ISREG(st->st_mode) && st->st_uid == geteuid() &&
        st->st_nlink == 1 && (st->st_mode & 07777) == 0600 && st->st_size == 0;
}

static int same_sentinel(int root, int fd) {
    struct stat opened, named;
    return private_root(root) && fstat(fd, &opened) == 0 && private_sentinel(&opened) &&
        fstatat(root, sentinel, &named, AT_SYMLINK_NOFOLLOW) == 0 && private_sentinel(&named) &&
        opened.st_dev == named.st_dev && opened.st_ino == named.st_ino;
}

static struct flock whole_file(short mode) {
    return (struct flock){.l_type = mode, .l_whence = SEEK_SET, .l_start = 0, .l_len = 0};
}

int wiff_career_lease_held(int root) {
    return writer_fd >= 0 && writer_pid == getpid() && same_sentinel(root, writer_fd);
}

int wiff_career_lease_acquire(int root) {
    /* Never open or close a second descriptor to the sentinel while owning
       its record lock. This also rules out a second root in one process. */
    if (writer_fd >= 0 || !private_root(root)) return 0;
    int fd = openat(root, sentinel, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0600);
    if (fd < 0) return 0;
    struct flock request = whole_file(F_WRLCK);
    if (!same_sentinel(root, fd) || fcntl(fd, F_SETLK, &request) != 0 ||
        !same_sentinel(root, fd)) {
        close(fd);
        return 0;
    }
    writer_pid = getpid();
    writer_fd = fd;
    return 1;
}

void wiff_career_lease_release(void) {
    if (writer_fd < 0 || writer_pid != getpid()) return;
    int fd = writer_fd;
    writer_fd = -1;
    writer_pid = 0;
    close(fd);
}

int wiff_career_lease_parent_alive(int root) {
    pid_t parent = getppid();
    /* A fork without exec is not the independent worker, and the owner
       must not open and close a second handle to its own sentinel. */
    if (writer_fd >= 0 || parent <= 1 || !private_root(root)) return 0;
    int fd = openat(root, sentinel, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK);
    if (fd < 0) return 0;
    struct flock conflict = whole_file(F_RDLCK);
    int valid = same_sentinel(root, fd) && fcntl(fd, F_GETLK, &conflict) == 0 &&
        conflict.l_type == F_WRLCK && conflict.l_pid == parent && getppid() == parent &&
        same_sentinel(root, fd);
    close(fd);
    return valid;
}
