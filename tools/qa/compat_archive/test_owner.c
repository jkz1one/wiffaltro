#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <unistd.h>

/* Test-only installed owner: the test stages an isolated fake profile. */
int main(int argc, char **argv) {
    if (argc != 3) return 1;
    const char *root = getenv("XDG_DATA_HOME");
    char leaf[4096];
    if (!root) return 1;
    int len = snprintf(leaf, sizeof leaf, "%s/WiffaltroCareerForwardQualification-v1", root);
    if (len <= 0 || (size_t)len >= sizeof leaf) return 1;
    int dir = open(leaf, O_RDONLY | O_DIRECTORY | O_NOFOLLOW);
    if (dir < 0 || flock(dir, LOCK_EX | LOCK_NB) || dup2(dir, 198) != 198) return 2;
    if (dir != 198) close(dir);
    pid_t child = fork();
    if (child == 0) {
        char *const args[] = {argv[1], argv[2], NULL};
        execv(argv[1], args);
        _exit(4);
    }
    int status;
    if (child < 0 || waitpid(child, &status, 0) != child) return 2;
    return WIFEXITED(status) ? WEXITSTATUS(status) : 2;
}
