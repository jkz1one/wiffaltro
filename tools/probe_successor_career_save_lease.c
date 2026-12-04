/*
 * Isolated POSIX/Darwin save-lease probe, not a launcher.
 * No game, save, or inherited environment authority is used.
 */
#define _POSIX_C_SOURCE 200809L
#define _DEFAULT_SOURCE
#define _DARWIN_C_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

enum { LEASE = 198 };
enum { AVAILABLE, BUSY, FAULT };

static int state(const char *root) {
    int fd = open(root, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct stat st;
    if (fd < 0) return FAULT;
    int result = FAULT;
    if (!fstat(fd, &st) && S_ISDIR(st.st_mode) && st.st_uid == geteuid() &&
        (st.st_mode & 0777) == 0700) {
        if (!flock(fd, LOCK_EX | LOCK_NB)) result = AVAILABLE;
        else if (errno == EWOULDBLOCK || errno == EAGAIN) result = BUSY;
    }
    close(fd);
    return result;
}

static pid_t reap(pid_t pid, int *status) {
    pid_t result;
    do result = waitpid(pid, status, 0); while (result < 0 && errno == EINTR);
    return result;
}

static int worker(const char *root) {
    /* This process has no writing capability from the original owner. A
       second, independent open must still see the owner's lease. */
    if (fcntl(LEASE, F_GETFD) >= 0 || errno != EBADF) return 11;
    return state(root) == BUSY ? 0 : 12;
}

static int owner(const char *self, const char *root) {
    struct stat actual, expected;
    if (fstat(LEASE, &actual) || lstat(root, &expected) ||
        !S_ISDIR(actual.st_mode) || actual.st_uid != geteuid() ||
        actual.st_dev != expected.st_dev || actual.st_ino != expected.st_ino ||
        state(root) != BUSY) return 13;
    pid_t pid = fork();
    if (pid < 0) return 14;
    if (pid == 0) {
        /* Never LOCK_UN on an inherited file description. */
        if (close(LEASE)) _exit(15);
        char *const args[] = {(char *)self, "--worker", (char *)root, NULL};
        execv(self, args);
        _exit(16);
    }
    int ws;
    if (reap(pid, &ws) != pid || !WIFEXITED(ws) || WEXITSTATUS(ws) ||
        state(root) != BUSY) return 17;
    if (write(STDOUT_FILENO, "R", 1) != 1) return 18;
    for (;;) pause();
}

static int probe(const char *self, const char *root, const char *link_path) {
    int safe = open(root, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    int result = 20;
    if (safe < 0) return result;
    if (state(root) != AVAILABLE || state(link_path) != FAULT) goto done;
    result++;
    if (fchmod(safe, 0755) || state(root) != FAULT ||
        fchmod(safe, 0700) || state(root) != AVAILABLE) goto done;
    result++;
    int stream[2];
    if (pipe(stream)) goto done;
    pid_t pid = fork();
    if (pid == 0) {
        if (close(stream[0]) || flock(safe, LOCK_EX | LOCK_NB) ||
            (safe == LEASE ? fcntl(safe, F_SETFD, 0) < 0 : dup2(safe, LEASE) < 0) ||
            (safe != LEASE && close(safe)) ||
            dup2(stream[1], STDOUT_FILENO) < 0 || close(stream[1])) _exit(23);
        char *const args[] = {(char *)self, "--owner", (char *)root, NULL};
        execv(self, args);
        _exit(24);
    }
    /* The referee must release its copy of the same open-file description,
       leaving only the owner/worker lifecycle as the source of lock state. */
    close(safe);
    safe = -1;
    close(stream[1]);
    if (pid <= 0) {
        close(stream[0]);
        goto done;
    }
    char ready = 0;
    struct pollfd notice = {.fd = stream[0], .events = POLLIN};
    ssize_t n = 0;
    if (poll(&notice, 1, 5000) > 0 && (notice.revents & POLLIN)) {
        do n = read(stream[0], &ready, 1); while (n < 0 && errno == EINTR);
    }
    close(stream[0]);
    int blocked = n == 1 && ready == 'R' && state(root) == BUSY;
    int ws;
    int signalled = kill(pid, SIGKILL);
    if (reap(pid, &ws) != pid || signalled || !WIFSIGNALED(ws) || WTERMSIG(ws) != SIGKILL ||
        !blocked || state(root) != AVAILABLE) goto done;
    result = 0;
done:
    if (safe >= 0) close(safe);
    return result;
}

int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], "--owner")) return owner(argv[0], argv[2]);
    if (argc == 3 && !strcmp(argv[1], "--worker")) return worker(argv[2]);
    if (argc != 1 || argv[0][0] != '/') {
        fprintf(stderr, "Run the probe with its absolute path and no arguments.\n");
        return 2;
    }
    char root[PATH_MAX], link_path[PATH_MAX];
    const char *base = getenv("TMPDIR");
    if (!base || !*base) base = "/tmp";
    if (base[0] != '/') return 3;
    int n = snprintf(root, sizeof root, "%s/wiffaltro-lease-XXXXXX", base);
    if (n <= 0 || (size_t)n >= sizeof root || !mkdtemp(root)) return 3;
    n = snprintf(link_path, sizeof link_path, "%s/alias", root);
    if (n <= 0 || (size_t)n >= sizeof link_path || symlink(".", link_path)) {
        rmdir(root);
        return 4;
    }
    int code = probe(argv[0], root, link_path);
    if (unlink(link_path) || rmdir(root)) return 5;
    if (code) {
        fprintf(stderr, "save lease probe failed: %d\n", code);
        return code;
    }
    puts("PASS private root, symlink refusal, owner exec, worker without lease, competing owner refusal, owner death and reacquire");
    return 0;
}
