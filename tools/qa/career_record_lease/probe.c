/* Test-only POSIX record-lease contract. Unused by shipped game code. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static const char leaf[] = "lease";
static const int lease_slot = 198;

static int open_lease(int root, int flags) {
    struct stat st;
    int fd = openat(root, leaf, flags | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    if (fstat(fd, &st) || !S_ISREG(st.st_mode) || st.st_nlink != 1 ||
        st.st_uid != geteuid() || (st.st_mode & 07777) != 0600) {
        close(fd);
        errno = EINVAL;
        return -1;
    }
    return fd;
}

static struct flock lock_request(short type) {
    /* The entire sentinel, including any future bytes. */
    return (struct flock){.l_type = type, .l_whence = SEEK_SET, .l_start = 0, .l_len = 0};
}

static pid_t writer(int root) {
    struct flock query = lock_request(F_RDLCK);
    int fd = open_lease(root, O_RDONLY);
    if (fd < 0) return -1;
    int result = fcntl(fd, F_GETLK, &query);
    close(fd);
    if (result < 0) return -1;
    if (query.l_type == F_UNLCK) return 0;
    return query.l_type == F_WRLCK ? query.l_pid : -1;
}

static int take(int fd) {
    struct flock request = lock_request(F_WRLCK);
    return fcntl(fd, F_SETLK, &request);
}

static int worker(const char *path) {
    if (fcntl(lease_slot, F_GETFD) != -1 || errno != EBADF) return 11;
    pid_t owner = getppid();
    int root = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (root < 0 || owner <= 1 || writer(root) != owner || getppid() != owner) return 12;
    return close(root) == 0 ? 0 : 13;
}

static int wait_for(pid_t pid, int *status) {
    pid_t w;
    do w = waitpid(pid, status, 0); while (w < 0 && errno == EINTR);
    return w == pid;
}

static int direct_worker_refused(const char *self, const char *path) {
    pid_t pid = fork();
    if (pid < 0) return 0;
    if (pid == 0) {
        char *const args[] = {(char *)self, "--worker", (char *)path, NULL};
        execv(self, args);
        _exit(14);
    }
    int status;
    return wait_for(pid, &status) && WIFEXITED(status) && WEXITSTATUS(status) == 12;
}

static int owner(const char *self, const char *path, int root, int ready) {
    int fd = open_lease(root, O_RDWR);
    if (fd < 0) return 21;
    if (fd != lease_slot) {
        if (dup2(fd, lease_slot) != lease_slot || close(fd)) return 22;
    }
    /* After taking this record lock, never open/close the sentinel again in
       this process. Closing ANY descriptor on that inode releases the lock. */
    if (fcntl(lease_slot, F_SETFD, FD_CLOEXEC) || take(lease_slot)) return 23;
    pid_t pid = fork();
    if (pid < 0) return 24;
    if (!pid) {
        char *const args[] = {(char *)self, "--worker", (char *)path, NULL};
        execv(self, args);
        _exit(25);
    }
    int status;
    if (!wait_for(pid, &status) || !WIFEXITED(status) || WEXITSTATUS(status)) return 26;
    if (write(ready, "R", 1) != 1) return 27;
    for (;;) pause();
}

static int exercise(const char *self, const char *path, int root) {
    if (symlinkat(".", root, leaf)) return 31;
    int unsafe = open_lease(root, O_RDWR);
    if (unsafe >= 0) close(unsafe);
    if (unlinkat(root, leaf, 0) || unsafe >= 0) return 32;
    int fd = open_lease(root, O_CREAT | O_EXCL | O_RDWR);
    if (fd < 0 || close(fd) || writer(root) != 0) return 33;
    int ready[2];
    if (pipe(ready)) return 34;
    pid_t pid = fork();
    if (pid == 0) {
        close(ready[0]);
        _exit(owner(self, path, root, ready[1]));
    }
    close(ready[1]);
    if (pid < 0) {
        close(ready[0]);
        return 35;
    }
    struct pollfd p = { .fd = ready[0], .events = POLLIN };
    char byte = 0;
    int armed = poll(&p, 1, 5000) > 0 && read(ready[0], &byte, 1) == 1 && byte == 'R';
    close(ready[0]);
    fd = open_lease(root, O_RDWR);
    int denied = fd >= 0 && take(fd) == -1 && (errno == EACCES || errno == EAGAIN);
    if (fd >= 0) close(fd);
    int saw_owner = writer(root) == pid && direct_worker_refused(self, path);
    int killed = kill(pid, SIGKILL) == 0;
    int status;
    if (!wait_for(pid, &status) || !killed || !WIFSIGNALED(status) || WTERMSIG(status) != SIGKILL ||
        !armed || !denied || !saw_owner || writer(root) != 0) return 36;
    fd = open_lease(root, O_RDWR);
    if (fd < 0) return 37;
    int retake = take(fd);
    close(fd);
    return retake == 0 ? 0 : 38;
}

int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], "--worker")) return worker(argv[2]);
    if (argc != 1 || argv[0][0] != '/') return 2;
    char path[] = "/tmp/wiffaltro-record-lease-XXXXXX";
    if (!mkdtemp(path)) return 3;
    int root = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    int status = root < 0 ? 4 : exercise(argv[0], path, root);
    if (root >= 0) {
        if (unlinkat(root, leaf, 0) && errno != ENOENT && status == 0) status = 5;
        if (close(root) && status == 0) status = 6;
    }
    if (rmdir(path) && status == 0) status = 7;
    if (status) {
        fprintf(stderr, "Record-lease probe failed: %d\n", status);
        return status;
    }
    puts("PASS record owner PID, exec worker without owner descriptor, wrong parent and contender refused, owner death releases, symlink refused");
    return 0;
}
