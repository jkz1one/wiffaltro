#define _GNU_SOURCE
#define _DARWIN_C_SOURCE
#include "recovery_command.h"
#include "record_lease.h"
#include "../../successor_career_recovery_linux.h"
#include <inttypes.h>
#include <stdlib.h>

static const char archive[] = "--career-recovery-archive-v1=";
static const char missing[] = "--career-restore-missing-v1=";
static const char unreadable[] = "--career-restore-unreadable-v1=";

static bool pin(const struct wiff_recovery_set *set, char out[WIFF_RECOVERY_REPLY]) {
    int n = snprintf(out, WIFF_RECOVERY_REPLY, "%ju:%ju", (uintmax_t)set->directory.st_dev,
                     (uintmax_t)set->directory.st_ino);
    if (n < 0 || n >= WIFF_RECOVERY_REPLY) return false;
    size_t used = (size_t)n;
    for (int i = 0; i < WIFF_SLOTS; ++i) {
        const struct wiff_member *member = &set->slots[i];
        const struct stat *st = &member->stamp;
        struct timespec m = wiff_recovery_mtime(st), c = wiff_recovery_ctime(st);
        size_t room = WIFF_RECOVERY_REPLY - used;
        n = member->present ? snprintf(out + used, room,
                ";%ju:%ju:%ju:%ju:%ju:%ju:%jd:%jd:%ld:%jd:%ld",
                (uintmax_t)st->st_dev, (uintmax_t)st->st_ino, (uintmax_t)st->st_mode,
                (uintmax_t)st->st_nlink, (uintmax_t)st->st_uid, (uintmax_t)st->st_gid,
                (intmax_t)st->st_size, (intmax_t)m.tv_sec, m.tv_nsec, (intmax_t)c.tv_sec, c.tv_nsec)
                : snprintf(out + used, room, ";-");
        if (n < 0 || (size_t)n >= room) return false;
        used += (size_t)n;
    }
    return true;
}

static bool unique_archive_suffix(char token[WIFF_RECOVERY_TOKEN_LEN + 1]) {
    unsigned char entropy[WIFF_RECOVERY_TOKEN_LEN / 2];
#if defined(__APPLE__)
    arc4random_buf(entropy, sizeof entropy);
#else
    if (getentropy(entropy, sizeof entropy)) return false;
#endif
    const char hex[] = "0123456789abcdef";
    for (size_t i = 0; i < sizeof entropy; ++i) {
        token[2 * i] = hex[entropy[i] >> 4];
        token[2 * i + 1] = hex[entropy[i] & 15];
    }
    token[WIFF_RECOVERY_TOKEN_LEN] = 0;
    return true;
}

int wiff_career_recovery(int root, const char *command, char out[WIFF_RECOVERY_REPLY]) {
    if (!out) return 3;
    out[0] = 0;
    if (!command || !wiff_career_lease_held(root) || strlen(command) >= WIFF_RECOVERY_REPLY + 64)
        return 3;
    const char *expected = NULL;
    bool backup = false, keep = false;
    if (!strcmp(command, "--career-backup-probe-v1")) backup = true;
    else if (!strcmp(command, "--career-recovery-probe-v1")) { /* Probe only. */ }
    else if (!strncmp(command, archive, sizeof archive - 1)) expected = command + sizeof archive - 1;
    else if (!strncmp(command, missing, sizeof missing - 1)) {
        backup = true; expected = command + sizeof missing - 1;
    } else if (!strncmp(command, unreadable, sizeof unreadable - 1)) {
        backup = true; keep = true; expected = command + sizeof unreadable - 1;
    } else return 3;

    struct wiff_recovery_set set;
    char current[WIFF_RECOVERY_REPLY];
    if (backup) {
        if (!wiff_recovery_inspect_backup(root, &set) ||
            (expected && set.slots[WIFF_PRIMARY].present != keep)) return 3;
    } else if (!wiff_recovery_inspect(root, &set) ||
               (!set.slots[WIFF_SAVE_STAGE].present && !set.slots[WIFF_BACKUP_STAGE].present)) return 3;
    if (!pin(&set, current)) return 3;
    if (!expected) {
        int n = snprintf(out, WIFF_RECOVERY_REPLY, "%s\n", current);
        return n > 0 && n < WIFF_RECOVERY_REPLY ? 0 : 3;
    }
    if (strcmp(expected, current)) return 3;
    char token[WIFF_RECOVERY_TOKEN_LEN + 1];
    if (!unique_archive_suffix(token)) return 3;
    if (backup) {
        char retained[WIFF_RESTORE_NAME_LIMIT];
        if (!wiff_career_lease_held(root)) return 3;
        enum wiff_restore_result result = wiff_restore_primary_copy(root, &set, token, keep, retained);
        if (result != WIFF_RESTORED) return result == WIFF_RESTORE_REFUSED ? 3 : 6;
        if (keep) snprintf(out, WIFF_RECOVERY_REPLY, "restored %s\n", retained);
        else snprintf(out, WIFF_RECOVERY_REPLY, "restored\n");
        return 0;
    }
    bool moved = false;
    for (enum wiff_slot slot = WIFF_SAVE_STAGE; slot <= WIFF_BACKUP_STAGE; ++slot) {
        if (!set.slots[slot].present) continue;
        if (!wiff_career_lease_held(root)) return moved ? 6 : 3;
        enum wiff_recovery_result result = wiff_recovery_quarantine_one(root, &set, slot, token);
        if (result != WIFF_ARCHIVED) return moved || result == WIFF_ARCHIVED_UNVERIFIED ? 6 : 3;
        set.slots[slot].present = false;
        moved = true;
    }
    if (!moved || !wiff_recovery_pins(root, &set)) return 6;
    snprintf(out, WIFF_RECOVERY_REPLY, "archived\n");
    return 0;
}
