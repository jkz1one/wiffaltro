#ifndef WIFFALTRO_SUCCESSOR_CAREER_RECOVERY_LINUX_H
#define WIFFALTRO_SUCCESSOR_CAREER_RECOVERY_LINUX_H

/* Native filesystem boundary only, not save verification. The filename is kept
 * for the existing Linux build. The caller must bind the exact owner/lock and strictly
 * verify the same committed primary before invoking quarantine. */
#include <errno.h>
#include <fcntl.h>
#if defined(__linux__)
#include <linux/fs.h>
#endif
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define WIFF_RECOVERY_SAVE "wiffaltro-installed-career-v1.json"
#define WIFF_RECOVERY_LIMIT (64 * 1024 * 1024)
#define WIFF_RECOVERY_TOKEN_LEN 32
enum wiff_slot { WIFF_PRIMARY, WIFF_PREVIOUS, WIFF_SAVE_STAGE, WIFF_BACKUP_STAGE, WIFF_SLOTS };
enum wiff_recovery_result { WIFF_REFUSED, WIFF_ARCHIVED, WIFF_ARCHIVED_UNVERIFIED };

struct wiff_member {
    bool present;
    struct stat stamp;
};

struct wiff_recovery_set {
    struct stat directory;
    struct wiff_member slots[WIFF_SLOTS];
};

static const char *const wiff_recovery_members[WIFF_SLOTS] = {
    WIFF_RECOVERY_SAVE, WIFF_RECOVERY_SAVE ".bak",
    WIFF_RECOVERY_SAVE ".tmp", WIFF_RECOVERY_SAVE ".bak.tmp",
};

/* Map only the OS primitives. If the volume cannot perform these operations,
   refuse rather than fall back to an overwrite or a split rename. */
static inline int wiff_recovery_rename(int fd, const char *from, const char *to, bool exchange) {
#if defined(__APPLE__)
    return renameatx_np(fd, from, fd, to, exchange ? RENAME_SWAP : RENAME_EXCL);
#elif defined(__linux__)
    return renameat2(fd, from, fd, to, exchange ? RENAME_EXCHANGE : RENAME_NOREPLACE);
#else
#error Unsupported native recovery platform
#endif
}

static inline struct timespec wiff_recovery_mtime(const struct stat *stamp) {
#if defined(__APPLE__)
    return stamp->st_mtimespec;
#else
    return stamp->st_mtim;
#endif
}

static inline struct timespec wiff_recovery_ctime(const struct stat *stamp) {
#if defined(__APPLE__)
    return stamp->st_ctimespec;
#else
    return stamp->st_ctim;
#endif
}

static inline bool wiff_time_same(struct timespec a, struct timespec b) {
    return a.tv_sec == b.tv_sec && a.tv_nsec == b.tv_nsec;
}

static inline bool wiff_file_same(const struct stat *a, const struct stat *b) {
    return a->st_dev == b->st_dev && a->st_ino == b->st_ino &&
           a->st_mode == b->st_mode && a->st_nlink == b->st_nlink &&
           a->st_uid == b->st_uid && a->st_gid == b->st_gid && a->st_size == b->st_size &&
           wiff_time_same(wiff_recovery_mtime(a), wiff_recovery_mtime(b));
}

static inline bool wiff_member_same(const struct wiff_member *a, const struct wiff_member *b) {
    return a->present == b->present && (!a->present ||
           (wiff_file_same(&a->stamp, &b->stamp) && wiff_time_same(wiff_recovery_ctime(&a->stamp), wiff_recovery_ctime(&b->stamp))));
}

static inline bool wiff_recovery_private_dir(int fd, struct stat *directory) {
    return fstat(fd, directory) == 0 && S_ISDIR(directory->st_mode) &&
           directory->st_uid == geteuid() && (directory->st_mode & 0077) == 0;
}

static inline bool wiff_recovery_regular(const struct stat *st) {
    return S_ISREG(st->st_mode) && st->st_nlink == 1 && st->st_uid == geteuid() &&
           !(st->st_mode & 0077) && st->st_size >= 0 && st->st_size <= WIFF_RECOVERY_LIMIT;
}

static inline bool wiff_recovery_inspect_mode(int fd, struct wiff_recovery_set *result, bool backup_review) {
    struct wiff_recovery_set value = {0};
    if (!result || !wiff_recovery_private_dir(fd, &value.directory)) return false;
    for (int i = 0; i < WIFF_SLOTS; ++i) {
        struct wiff_member *member = &value.slots[i];
        if (fstatat(fd, wiff_recovery_members[i], &member->stamp, AT_SYMLINK_NOFOLLOW)) {
            if (errno != ENOENT || (i == WIFF_PRIMARY && !backup_review)) return false;
            continue;
        }
        if (!wiff_recovery_regular(&member->stamp) ||
            (i <= WIFF_PREVIOUS && member->stamp.st_size == 0 && !(backup_review && i == WIFF_PRIMARY))) return false;
        member->present = true;
    }
    if (backup_review && (!value.slots[WIFF_PREVIOUS].present ||
        value.slots[WIFF_SAVE_STAGE].present || value.slots[WIFF_BACKUP_STAGE].present)) return false;
    *result = value;
    return true;
}

static inline bool wiff_recovery_inspect(int fd, struct wiff_recovery_set *result) {
    return wiff_recovery_inspect_mode(fd, result, false);
}

/* Read-only inspection with no promotion. The engine must still verify the
 * exact previous payload, and never offer it over an intact primary. */
static inline bool wiff_recovery_inspect_backup(int fd, struct wiff_recovery_set *result) {
    return wiff_recovery_inspect_mode(fd, result, true);
}

static inline bool wiff_recovery_pins(int fd, const struct wiff_recovery_set *expected) {
    struct wiff_recovery_set current;
    if (!expected || !wiff_recovery_inspect(fd, &current) ||
        current.directory.st_dev != expected->directory.st_dev ||
        current.directory.st_ino != expected->directory.st_ino) return false;
    for (int i = 0; i < WIFF_SLOTS; ++i)
        if (!wiff_member_same(&current.slots[i], &expected->slots[i])) return false;
    return true;
}

/* No caller paths, no clobber, no promotion and no replacement of either
 * committed slot. Refresh all inherited pins before each successive stage.
 * A post-rename failure is not a retryable refusal; keep the archived entry. */
static inline enum wiff_recovery_result wiff_recovery_quarantine_one(
    int fd, const struct wiff_recovery_set *expected, enum wiff_slot slot, const char *token) {
    if (!expected || !token || (slot != WIFF_SAVE_STAGE && slot != WIFF_BACKUP_STAGE) ||
        !expected->slots[slot].present) return WIFF_REFUSED;
    for (int i = 0; i < WIFF_RECOVERY_TOKEN_LEN; ++i)
        if (!((token[i] >= 'a' && token[i] <= 'f') || (token[i] >= '0' && token[i] <= '9')))
            return WIFF_REFUSED;
    if (token[WIFF_RECOVERY_TOKEN_LEN] != '\0' || !wiff_recovery_pins(fd, expected)) return WIFF_REFUSED;
    char destination[sizeof "wiffaltro-recovery-" + WIFF_RECOVERY_TOKEN_LEN + sizeof "-backup.stage"];
    int n = snprintf(destination, sizeof destination, "wiffaltro-recovery-%s-%s.stage", token,
                     slot == WIFF_SAVE_STAGE ? "primary" : "backup");
    if (n < 0 || (size_t)n >= sizeof destination) return WIFF_REFUSED;

    int source = openat(fd, wiff_recovery_members[slot], O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (source < 0) return WIFF_REFUSED;
    struct wiff_member actual = {.present = true};
    bool staged = fstat(source, &actual.stamp) == 0 && wiff_recovery_regular(&actual.stamp) &&
                  wiff_member_same(&actual, &expected->slots[slot]) && fsync(source) == 0;
    if (!staged || !wiff_recovery_pins(fd, expected) ||
        wiff_recovery_rename(fd, wiff_recovery_members[slot], destination, false) != 0) {
        close(source);
        return WIFF_REFUSED;
    }

    struct wiff_recovery_set remaining;
    struct stat archived;
    bool verified = fsync(fd) == 0 &&
        fstatat(fd, destination, &archived, AT_SYMLINK_NOFOLLOW) == 0 &&
        wiff_file_same(&archived, &actual.stamp) &&
        wiff_recovery_inspect(fd, &remaining) && !remaining.slots[slot].present;
    for (int i = 0; verified && i < WIFF_SLOTS; ++i)
        if (i != (int)slot) verified = wiff_member_same(&remaining.slots[i], &expected->slots[i]);
    close(source);
    return verified ? WIFF_ARCHIVED : WIFF_ARCHIVED_UNVERIFIED;
}
/* Recovery copies a verified previous save; the caller validates content
 * and obtains explicit intent. An unreadable primary may only be replaced
 * by an exchange that retains its exact inode under a distinct name. */
enum wiff_restore_result { WIFF_RESTORE_REFUSED, WIFF_RESTORED, WIFF_RESTORED_UNVERIFIED };

static inline bool wiff_recovery_backup_pins(int fd, const struct wiff_recovery_set *previous) {
    struct wiff_recovery_set current;
    if (!previous || !wiff_recovery_inspect_backup(fd, &current) ||
        current.directory.st_dev != previous->directory.st_dev ||
        current.directory.st_ino != previous->directory.st_ino) return false;
    for (int i = 0; i < WIFF_SLOTS; ++i)
        if (!wiff_member_same(&current.slots[i], &previous->slots[i])) return false;
    return true;
}

static inline bool wiff_restore_exact_copy(int input, int output, off_t length) {
    unsigned char buffer[16384];
    while (length > 0) {
        size_t limit = length < (off_t)sizeof buffer ? (size_t)length : sizeof buffer;
        ssize_t n = read(input, buffer, limit);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return false;
        size_t sent = 0;
        while (sent < (size_t)n) {
            ssize_t k = write(output, buffer + sent, (size_t)n - sent);
            if (k < 0 && errno == EINTR) continue;
            if (k <= 0) return false;
            sent += (size_t)k;
        }
        length -= n;
    }
    ssize_t more;
    do { more = read(input, buffer, 1); } while (more < 0 && errno == EINTR);
    return more == 0;
}

#define WIFF_RESTORE_NAME_LIMIT (sizeof "wiffaltro-recovery-" + WIFF_RECOVERY_TOKEN_LEN + sizeof "-unreadable.stage")

static inline enum wiff_restore_result wiff_restore_primary_copy(
        int fd, const struct wiff_recovery_set *previous, const char *token,
        bool keep_primary, char archive[WIFF_RESTORE_NAME_LIMIT]) {
    if (archive) archive[0] = '\0';
    if (!previous || !token || previous->slots[WIFF_PRIMARY].present != keep_primary ||
        (keep_primary && !archive) || !previous->slots[WIFF_PREVIOUS].present ||
        !wiff_recovery_backup_pins(fd, previous)) return WIFF_RESTORE_REFUSED;
    for (int i = 0; i < WIFF_RECOVERY_TOKEN_LEN; ++i)
        if (!((token[i] >= 'a' && token[i] <= 'f') || (token[i] >= '0' && token[i] <= '9')))
            return WIFF_RESTORE_REFUSED;
    if (token[WIFF_RECOVERY_TOKEN_LEN] != '\0') return WIFF_RESTORE_REFUSED;
    char stage[WIFF_RESTORE_NAME_LIMIT];
    int n = snprintf(stage, sizeof stage, "wiffaltro-recovery-%s-%s.stage", token,
                     keep_primary ? "unreadable" : "restore");
    if (n < 0 || (size_t)n >= sizeof stage) return WIFF_RESTORE_REFUSED;
    int backup = openat(fd, wiff_recovery_members[WIFF_PREVIOUS], O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (backup < 0) return WIFF_RESTORE_REFUSED;
    struct wiff_member input = {.present = true};
    if (fstat(backup, &input.stamp) != 0 || !wiff_recovery_regular(&input.stamp) ||
        !wiff_member_same(&input, &previous->slots[WIFF_PREVIOUS])) {
        close(backup);
        return WIFF_RESTORE_REFUSED;
    }
    int old_primary = -1;
    if (keep_primary) {
        struct wiff_member active = {.present = true};
        old_primary = openat(fd, wiff_recovery_members[WIFF_PRIMARY], O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
        if (old_primary < 0 || fstat(old_primary, &active.stamp) != 0 ||
            !wiff_member_same(&active, &previous->slots[WIFF_PRIMARY]) || fsync(old_primary) != 0) {
            if (old_primary >= 0) close(old_primary);
            close(backup);
            return WIFF_RESTORE_REFUSED;
        }
    }
    int output = openat(fd, stage, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (output < 0) {
        if (old_primary >= 0) close(old_primary);
        close(backup);
        return WIFF_RESTORE_REFUSED;
    }
    struct stat staged, named;
    bool copied = wiff_restore_exact_copy(backup, output, input.stamp.st_size) && fsync(output) == 0 &&
        fstat(output, &staged) == 0 && wiff_recovery_regular(&staged) &&
        staged.st_size == input.stamp.st_size && fstatat(fd, stage, &named, AT_SYMLINK_NOFOLLOW) == 0 &&
        wiff_file_same(&staged, &named) && wiff_recovery_backup_pins(fd, previous);
    bool moved = copied && wiff_recovery_rename(fd, stage, wiff_recovery_members[WIFF_PRIMARY], keep_primary) == 0;
    if (!moved) {
        /* Remove only the temporary inode that this call created. */
        if (fstat(output, &staged) == 0 && fstatat(fd, stage, &named, AT_SYMLINK_NOFOLLOW) == 0 &&
            wiff_file_same(&staged, &named)) unlinkat(fd, stage, 0);
        close(output);
        if (old_primary >= 0) close(old_primary);
        close(backup);
        return WIFF_RESTORE_REFUSED;
    }
    /* After an exchange, the old inode is now the archive. Never unlink it. */
    if (keep_primary) memcpy(archive, stage, (size_t)n + 1);
    struct wiff_recovery_set after;
    struct stat retained;
    bool verified = fsync(fd) == 0 && wiff_recovery_inspect_backup(fd, &after) &&
        after.directory.st_dev == previous->directory.st_dev && after.directory.st_ino == previous->directory.st_ino &&
        after.slots[WIFF_PRIMARY].present && wiff_file_same(&after.slots[WIFF_PRIMARY].stamp, &staged) &&
        wiff_member_same(&after.slots[WIFF_PREVIOUS], &previous->slots[WIFF_PREVIOUS]) &&
        (!keep_primary || (fstatat(fd, stage, &retained, AT_SYMLINK_NOFOLLOW) == 0 &&
                           wiff_file_same(&retained, &previous->slots[WIFF_PRIMARY].stamp)));
    close(output);
    if (old_primary >= 0) close(old_primary);
    close(backup);
    return verified ? WIFF_RESTORED : WIFF_RESTORED_UNVERIFIED;
}

static inline enum wiff_restore_result wiff_restore_missing_primary(
        int fd, const struct wiff_recovery_set *previous, const char *token) {
    return wiff_restore_primary_copy(fd, previous, token, false, NULL);
}
#endif
