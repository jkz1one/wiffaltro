#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/prctl.h>
#include <unistd.h>

#ifdef WIFFALTRO_FORWARD_CATALOG
#include <inttypes.h>
#include <sys/random.h>
#include "successor_career_recovery_linux.h"
#define DATA_LEAF "WiffaltroCareerForwardQualification-v1"
#define UNSAFE_LEAF_MODE 0077
#else
#define DATA_LEAF "WiffaltroCareerQualification-v1"
#define UNSAFE_LEAF_MODE 0022
#endif
#define LOCK_FD 198
#define WORKER_ARG "--starter-npc-v1="

/* Walk the fixed data path without traversing symlinks. Lock the career
 * directory itself, not a temporary file or a file in the install folder. */
static int open_data_leaf(const char *path) {
    if (!path || path[0] != '/') return -1;
    char *copy = strdup(path);
    if (!copy) return -1;
    int fd = open("/", O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    char *state = NULL;
    for (char *part = strtok_r(copy, "/", &state); fd >= 0 && part;
         part = strtok_r(NULL, "/", &state)) {
        if (!strcmp(part, ".") || !strcmp(part, "..")) {
            close(fd);
            fd = -1;
            break;
        }
        if (mkdirat(fd, part, 0700) && errno != EEXIST) {
            close(fd);
            fd = -1;
            break;
        }
        int child = openat(fd, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        close(fd);
        fd = child;
    }
    free(copy);
    return fd;
}

/* Bind a child to the same directory and the live installed owner's lock. */
static int parent_holds_lock(pid_t parent, const char *path) {
    struct stat inherited, target;
    if (parent <= 1 || fstat(LOCK_FD, &inherited) || lstat(path, &target) ||
        !S_ISDIR(inherited.st_mode) || inherited.st_dev != target.st_dev ||
        inherited.st_ino != target.st_ino || inherited.st_uid != geteuid()) return 0;
    FILE *info = fopen("/proc/self/fdinfo/198", "re");
    if (!info) return 0;
    char line[256];
    int has_lock = 0;
    for (int i = 0; i < 16 && fgets(line, sizeof(line), info); ++i) {
        long owner;
        if (sscanf(line, "lock: %*u: FLOCK ADVISORY WRITE %ld", &owner) == 1 && owner == (long)parent) {
            has_lock = 1;
            break;
        }
    }
    fclose(info);
    return has_lock;
}

/* A worker is spawned only by the graphical owner and must never keep a
 * reference to its locked file description. Do not use LOCK_UN here. */
static int installed_worker(char *game, char *arg, const char *path) {
    const pid_t parent = getppid();
    if (!parent_holds_lock(parent, path) || prctl(PR_SET_PDEATHSIG, SIGKILL) ||
        getppid() != parent || close(LOCK_FD)) return 3;
    char *const launch[] = {game, "--headless", "--fixed-fps", "60", "--", arg, NULL};
    execv(game, launch);
    return 4;
}

#ifdef WIFFALTRO_FORWARD_CATALOG
#define RECOVERY_PROBE "--career-recovery-probe-v1"
#define BACKUP_PROBE "--career-backup-probe-v1"
#define RESTORE_MISSING "--career-restore-missing-v1="
#define RESTORE_UNREADABLE "--career-restore-unreadable-v1="
#define RECOVERY_ARCHIVE "--career-recovery-archive-v1="
#define RECOVERY_PIN_LIMIT 1024

static bool recovery_pin(const struct wiff_recovery_set *set, char out[RECOVERY_PIN_LIMIT]) {
    int count = snprintf(out, RECOVERY_PIN_LIMIT, "%ju:%ju",
                         (uintmax_t)set->directory.st_dev, (uintmax_t)set->directory.st_ino);
    if (count < 0 || count >= RECOVERY_PIN_LIMIT) return false;
    size_t used = (size_t)count;
    for (int i = 0; i < WIFF_SLOTS; ++i) {
        const struct wiff_member *member = &set->slots[i];
        const struct stat *st = &member->stamp;
        size_t room = RECOVERY_PIN_LIMIT - used;
        count = member->present ? snprintf(out + used, room,
                ";%ju:%ju:%ju:%ju:%ju:%ju:%jd:%jd:%ld:%jd:%ld",
                (uintmax_t)st->st_dev, (uintmax_t)st->st_ino, (uintmax_t)st->st_mode,
                (uintmax_t)st->st_nlink, (uintmax_t)st->st_uid, (uintmax_t)st->st_gid,
                (intmax_t)st->st_size, (intmax_t)st->st_mtim.tv_sec, st->st_mtim.tv_nsec,
                (intmax_t)st->st_ctim.tv_sec, st->st_ctim.tv_nsec)
                : snprintf(out + used, room, ";-");
        if (count < 0 || (size_t)count >= room) return false;
        used += (size_t)count;
    }
    return true;
}

static int installed_recovery(const char *game, const char *path, const char *expected, bool backup_review, bool keep_primary) {
    const pid_t parent = getppid();
    char executable[64];
    int length = snprintf(executable, sizeof executable, "/proc/%ld/exe", (long)parent);
    struct stat caller, packaged;
    if (length < 0 || (size_t)length >= sizeof executable || !parent_holds_lock(parent, path) ||
        stat(executable, &caller) || lstat(game, &packaged) || !S_ISREG(packaged.st_mode) ||
        caller.st_dev != packaged.st_dev || caller.st_ino != packaged.st_ino ||
        prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != parent) return 3;
    struct wiff_recovery_set set;
    char pin[RECOVERY_PIN_LIMIT];
    if (backup_review) {
        if (!wiff_recovery_inspect_backup(LOCK_FD, &set) || !recovery_pin(&set, pin)) return 3;
        if (expected && set.slots[WIFF_PRIMARY].present != keep_primary) return 3;
    } else if (!wiff_recovery_inspect(LOCK_FD, &set) ||
        (!set.slots[WIFF_SAVE_STAGE].present && !set.slots[WIFF_BACKUP_STAGE].present) ||
        !recovery_pin(&set, pin)) return 3;
    if (!expected) {
        puts(pin);
        return 0;
    }
    if (strcmp(expected, pin)) return 3;
    unsigned char random[WIFF_RECOVERY_TOKEN_LEN / 2];
    if (getrandom(random, sizeof random, 0) != (ssize_t)sizeof random) return 3;
    const char hex[] = "0123456789abcdef";
    char token[WIFF_RECOVERY_TOKEN_LEN + 1] = {0};
    for (size_t i = 0; i < sizeof random; ++i) {
        token[2 * i] = hex[random[i] >> 4];
        token[2 * i + 1] = hex[random[i] & 15];
    }
    if (backup_review) {
        if (getppid() != parent) return 3;
        char archived[WIFF_RESTORE_NAME_LIMIT];
        enum wiff_restore_result result = wiff_restore_primary_copy(LOCK_FD, &set, token, keep_primary, archived);
        if (result != WIFF_RESTORED) return result == WIFF_RESTORE_REFUSED ? 3 : 6;
        if (keep_primary) printf("restored %s\n", archived);
        else puts("restored");
        return 0;
    }
    bool moved = false;
    for (enum wiff_slot slot = WIFF_SAVE_STAGE; slot <= WIFF_BACKUP_STAGE; ++slot) {
        if (!set.slots[slot].present) continue;
        if (getppid() != parent) return moved ? 6 : 3;
        enum wiff_recovery_result result = wiff_recovery_quarantine_one(LOCK_FD, &set, slot, token);
        if (result != WIFF_ARCHIVED) return moved || result == WIFF_ARCHIVED_UNVERIFIED ? 6 : 3;
        moved = true;
        set.slots[slot].present = false;
    }
    if (!moved || !wiff_recovery_pins(LOCK_FD, &set)) return 6;
    puts("archived");
    return 0;
}
#endif

#if defined(WIFFALTRO_FORWARD_CATALOG) && defined(WIFFALTRO_COMPAT_READER)
#include "successor_career_compat_linux.h"
#include "successor_career_compat_stage_linux.h"
#endif

int main(int argc, char **argv) {
#ifdef WIFFALTRO_FORWARD_CATALOG
    /* A separate native profile; keep the original qualification behavior. */
    umask(0077);
#endif
    const int npc_worker = argc == 2 && strlen(argv[1]) <= 480 &&
                           !strncmp(argv[1], WORKER_ARG, sizeof WORKER_ARG - 1);
#ifdef WIFFALTRO_FORWARD_CATALOG
    const char d1_read_arg[] = "--dugout-d1-read-v1=";
    const int d1_worker = argc == 2 && strlen(argv[1]) <= 480 &&
                          !strncmp(argv[1], d1_read_arg, sizeof d1_read_arg - 1);
    const char dynasty_arg[] = "--earned-dynasty-npc-v1=";
    const int dynasty_worker = argc == 2 && strlen(argv[1]) <= 480 &&
                               !strncmp(argv[1], dynasty_arg, sizeof dynasty_arg - 1);
    const int worker = npc_worker || d1_worker || dynasty_worker;
#ifdef WIFFALTRO_COMPAT_READER
    const int compat_read = argc == 2 && !strncmp(argv[1], COMPAT_PREFIX, sizeof COMPAT_PREFIX - 1);
    const int compat_stage = argc == 2 && !strncmp(argv[1], COMPAT_STAGE_PREFIX, sizeof COMPAT_STAGE_PREFIX - 1);
#ifdef WIFFALTRO_STANDARD_COMPAT_STAGE
    const int standard_stage = argc == 2 && !strncmp(argv[1], STANDARD_STAGE_PREFIX, sizeof STANDARD_STAGE_PREFIX - 1);
#else
    const int standard_stage = 0;
#endif
#ifdef WIFFALTRO_STANDARD_COMPAT_OPEN
    const int standard_open = argc == 2 && !strcmp(argv[1], STANDARD_OPEN_ARG);
    const int standard_open_check = argc == 2 && !strcmp(argv[1], STANDARD_OPEN_CHECK_ARG);
#else
    const int standard_open = 0, standard_open_check = 0;
#endif
#endif
    const int recovery_probe = argc == 2 && !strcmp(argv[1], RECOVERY_PROBE);
    const int backup_probe = argc == 2 && !strcmp(argv[1], BACKUP_PROBE);
    const int restore_missing = argc == 2 &&
        strlen(argv[1]) < sizeof RESTORE_MISSING + RECOVERY_PIN_LIMIT &&
        !strncmp(argv[1], RESTORE_MISSING, sizeof RESTORE_MISSING - 1);
    const int restore_unreadable = argc == 2 &&
        strlen(argv[1]) < sizeof RESTORE_UNREADABLE + RECOVERY_PIN_LIMIT &&
        !strncmp(argv[1], RESTORE_UNREADABLE, sizeof RESTORE_UNREADABLE - 1);
    const int recovery_archive = argc == 2 &&
        strlen(argv[1]) < sizeof RECOVERY_ARCHIVE + RECOVERY_PIN_LIMIT &&
        !strncmp(argv[1], RECOVERY_ARCHIVE, sizeof RECOVERY_ARCHIVE - 1);
#else
    const int worker = npc_worker;
#endif
    if (argc != 1 && !worker
#ifdef WIFFALTRO_FORWARD_CATALOG
        && !recovery_probe && !recovery_archive && !backup_probe && !restore_missing && !restore_unreadable
#ifdef WIFFALTRO_COMPAT_READER
        && !compat_read && !compat_stage && !standard_stage && !standard_open && !standard_open_check
#endif
#endif
    ) {
        fputs("Wiffaltro Career Qualification does not accept launch arguments.\n", stderr);
        return 3;
    }
    char game[PATH_MAX];
    ssize_t size = readlink("/proc/self/exe", game, sizeof(game) - 1);
    if (size <= 0 || (size_t)size >= sizeof(game) - 1) return 4;
    game[size] = '\0';
    char *base = strrchr(game, '/');
    if (!base || (size_t)(base - game) + sizeof "/Wiffaltro.x86_64" > sizeof(game)) return 4;
    strcpy(base + 1, "Wiffaltro.x86_64");

    char path[PATH_MAX];
    const char *data = getenv("XDG_DATA_HOME");
    const char *home = getenv("HOME");
    int n = data && *data ? snprintf(path, sizeof(path), "%s/" DATA_LEAF, data)
                         : home && *home ? snprintf(path, sizeof(path), "%s/.local/share/" DATA_LEAF, home) : -1;
    if (n < 0 || (size_t)n >= sizeof(path)) return 4;
#ifdef WIFFALTRO_FORWARD_CATALOG
#ifdef WIFFALTRO_COMPAT_READER
    if (compat_read) return installed_compat_read(game, path, argv[1]);
    if (compat_stage || standard_stage) return installed_compat_stage(game, path, argv[1], standard_stage);
#ifdef WIFFALTRO_STANDARD_COMPAT_OPEN
    if (standard_open || standard_open_check)
        return installed_standard_compat_open(game, path, standard_open_check);
#endif
#endif
    if (restore_missing)
        return installed_recovery(game, path, argv[1] + sizeof RESTORE_MISSING - 1, true, false);
    if (restore_unreadable)
        return installed_recovery(game, path, argv[1] + sizeof RESTORE_UNREADABLE - 1, true, true);
    if (recovery_probe || recovery_archive || backup_probe)
        return installed_recovery(game, path, recovery_archive ? argv[1] + sizeof RECOVERY_ARCHIVE - 1 : NULL, backup_probe, false);
#endif
    if (worker) return installed_worker(game, argv[1], path);
    int fd = open_data_leaf(path);
    struct stat st;
    if (fd < 0 || fstat(fd, &st) || st.st_uid != geteuid() || (st.st_mode & UNSAFE_LEAF_MODE)) {
        fputs("Wiffaltro could not open a private career folder. No save was opened.\n", stderr);
        return 4;
    }
    if (flock(fd, LOCK_EX | LOCK_NB)) {
        if (errno == EWOULDBLOCK) {
            fputs("Wiffaltro is already open for this career. No save was opened.\n", stderr);
            return 5;
        }
        fputs("Wiffaltro could not lock the career folder. No save was opened.\n", stderr);
        return 4;
    }
    if (fd == LOCK_FD ? fcntl(fd, F_SETFD, 0) < 0 : dup2(fd, LOCK_FD) < 0) return 4;
    if (fd != LOCK_FD) close(fd);

    /* exec keeps both the flock and its PID through the actual game lifetime. */
    char *const launch[] = {game, NULL};
    execv(game, launch);
    perror("Wiffaltro could not start");
    return 4;
}
