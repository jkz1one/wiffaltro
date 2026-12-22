#define _GNU_SOURCE
#define _DARWIN_C_SOURCE
#include <assert.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

/* Test-only failure injection, no platform-specific linker wrapping. */
static int test_fsync(int fd);
#define fsync test_fsync
#include "../../successor_career_recovery_linux.h"
#undef fsync

static const char token[] = "00112233445566778899aabbccddeeff";
static const char qhead[] = "wiffaltro-recovery-00112233445566778899aabbccddeeff-primary.stage";
static bool fail_directory_sync;
static int test_fsync(int fd) {
    struct stat st;
    if (fail_directory_sync && fstat(fd, &st) == 0 && S_ISDIR(st.st_mode)) {
        errno = EIO;
        return -1;
    }
    return fsync(fd);
}

static const char qback[] = "wiffaltro-recovery-00112233445566778899aabbccddeeff-backup.stage";

static void write_exact(int dir, const char *name, const char *text) {
    int fd = openat(dir, name, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
    assert(fd >= 0);
    assert(write(fd, text, strlen(text)) == (ssize_t)strlen(text));
    assert(close(fd) == 0);
}

static void check_exact(int dir, const char *name, const char *wanted) {
    char buffer[128];
    int fd = openat(dir, name, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    assert(fd >= 0);
    const size_t n = strlen(wanted);
    assert(read(fd, buffer, sizeof buffer) == (ssize_t)n);
    assert(memcmp(buffer, wanted, n) == 0);
    assert(close(fd) == 0);
}

int main(int argc, char **argv) {
    assert(argc == 2);
    int dir = open(argv[1], O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    assert(dir >= 0 && flock(dir, LOCK_EX | LOCK_NB) == 0);
    const char *head = wiff_recovery_members[WIFF_PRIMARY];
    const char *back = wiff_recovery_members[WIFF_PREVIOUS];
    const char *temp = wiff_recovery_members[WIFF_SAVE_STAGE];
    const char *btemp = wiff_recovery_members[WIFF_BACKUP_STAGE];
    struct wiff_recovery_set set, fresh;

    assert(!wiff_recovery_inspect(dir, &set));
    write_exact(dir, head, "committed current result");
    write_exact(dir, back, "committed previous result");
    write_exact(dir, temp, "uncommitted");
    write_exact(dir, btemp, "");
    assert(wiff_recovery_inspect(dir, &set));
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_PRIMARY, token) == WIFF_REFUSED);
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, "../other") == WIFF_REFUSED);

    /* An existing archive must never be clobbered. */
    write_exact(dir, qhead, "older archived attempt");
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, token) == WIFF_REFUSED);
    check_exact(dir, qhead, "older archived attempt");
    check_exact(dir, temp, "uncommitted");
    assert(unlinkat(dir, qhead, 0) == 0);

    /* A changed primary invalidates a previously reviewed plan. */
    assert(renameat(dir, head, dir, "prior-head") == 0);
    write_exact(dir, head, "different committed result");
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, token) == WIFF_REFUSED);
    assert(renameat(dir, "prior-head", dir, head) == 0);

    assert(wiff_recovery_inspect(dir, &set));
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, token) == WIFF_ARCHIVED);
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_BACKUP_STAGE, token) == WIFF_REFUSED);
    assert(wiff_recovery_inspect(dir, &fresh));
    assert(!fresh.slots[WIFF_SAVE_STAGE].present && fresh.slots[WIFF_BACKUP_STAGE].present);
    assert(wiff_recovery_quarantine_one(dir, &fresh, WIFF_BACKUP_STAGE, token) == WIFF_ARCHIVED);
    check_exact(dir, qhead, "uncommitted");
    check_exact(dir, qback, "");
    check_exact(dir, head, "committed current result");
    check_exact(dir, back, "committed previous result");
    assert(wiff_recovery_inspect(dir, &fresh));
    assert(!fresh.slots[WIFF_SAVE_STAGE].present && !fresh.slots[WIFF_BACKUP_STAGE].present);

    assert(symlinkat(qhead, dir, temp) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(unlinkat(dir, temp, 0) == 0);
    assert(mkfifoat(dir, temp, 0600) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(unlinkat(dir, temp, 0) == 0);
    assert(linkat(dir, head, dir, temp, 0) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(unlinkat(dir, temp, 0) == 0);
    assert(mkdirat(dir, temp, 0700) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(unlinkat(dir, temp, AT_REMOVEDIR) == 0);
    int big = openat(dir, temp, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
    assert(big >= 0 && ftruncate(big, WIFF_RECOVERY_LIMIT + 1) == 0 && close(big) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(unlinkat(dir, temp, 0) == 0);
    assert(fchmod(dir, 0755) == 0 && !wiff_recovery_inspect(dir, &set));
    assert(fchmod(dir, 0700) == 0 && wiff_recovery_inspect(dir, &set));

    assert(unlinkat(dir, qhead, 0) == 0); /* Clear only this disposable QA archive. */
    write_exact(dir, temp, "staged bytes despite sync error");
    assert(wiff_recovery_inspect(dir, &set));
    fail_directory_sync = true;
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, token) == WIFF_ARCHIVED_UNVERIFIED);
    fail_directory_sync = false;
    check_exact(dir, qhead, "staged bytes despite sync error");
    assert(wiff_recovery_quarantine_one(dir, &set, WIFF_SAVE_STAGE, token) == WIFF_REFUSED);
    check_exact(dir, head, "committed current result");
    check_exact(dir, back, "committed previous result");
    /* Backup inspection does not move the primary, backup or any stage.
     * A missing/empty primary is allowed only in this new read-only probe. */
    assert(wiff_recovery_inspect_backup(dir, &set));
    assert(set.slots[WIFF_PRIMARY].present && set.slots[WIFF_PREVIOUS].present);
    assert(wiff_recovery_inspect_backup(dir, &fresh) &&
           wiff_member_same(&fresh.slots[WIFF_PRIMARY], &set.slots[WIFF_PRIMARY]) &&
           wiff_member_same(&fresh.slots[WIFF_PREVIOUS], &set.slots[WIFF_PREVIOUS]));
    assert(unlinkat(dir, head, 0) == 0);
    assert(!wiff_recovery_inspect(dir, &set));
    assert(wiff_recovery_inspect_backup(dir, &set) && !set.slots[WIFF_PRIMARY].present);
    check_exact(dir, back, "committed previous result");
    write_exact(dir, head, "");
    assert(!wiff_recovery_inspect(dir, &set) && wiff_recovery_inspect_backup(dir, &set));
    check_exact(dir, head, "");
    write_exact(dir, temp, "unfinished test fixture");
    assert(!wiff_recovery_inspect_backup(dir, &set));
    check_exact(dir, temp, "unfinished test fixture");
    assert(unlinkat(dir, temp, 0) == 0 && unlinkat(dir, back, 0) == 0);
    assert(!wiff_recovery_inspect_backup(dir, &set));
    assert(symlinkat(head, dir, back) == 0);
    assert(!wiff_recovery_inspect_backup(dir, &set));
    assert(unlinkat(dir, back, 0) == 0);
    assert(mkfifoat(dir, back, 0600) == 0 && !wiff_recovery_inspect_backup(dir, &set));
    assert(unlinkat(dir, back, 0) == 0);
    /* Restore a missing primary by copy, never by moving or replacing the
     * previous slot. Use only the two placeholder fixtures in this test. */
    assert(unlinkat(dir, head, 0) == 0);
    write_exact(dir, back, "new missing-primary backup");
    assert(wiff_recovery_inspect_backup(dir, &set));
    assert(wiff_restore_missing_primary(dir, &set, "../other") == WIFF_RESTORE_REFUSED);
    write_exact(dir, head, "competing primary");
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORE_REFUSED);
    check_exact(dir, head, "competing primary");
    assert(unlinkat(dir, head, 0) == 0);
    assert(renameat(dir, back, dir, "hold-original-backup") == 0);
    write_exact(dir, back, "changed previous save");
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORE_REFUSED);
    assert(unlinkat(dir, back, 0) == 0);
    assert(renameat(dir, "hold-original-backup", dir, back) == 0);
    assert(wiff_recovery_inspect_backup(dir, &set));
    const char collision[] = "wiffaltro-recovery-00112233445566778899aabbccddeeff-restore.stage";
    write_exact(dir, collision, "older recovery evidence");
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORE_REFUSED);
    check_exact(dir, collision, "older recovery evidence");
    assert(unlinkat(dir, collision, 0) == 0);
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORED);
    check_exact(dir, head, "new missing-primary backup");
    check_exact(dir, back, "new missing-primary backup");
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORE_REFUSED);
    assert(unlinkat(dir, head, 0) == 0);
    assert(wiff_recovery_inspect_backup(dir, &set));
    fail_directory_sync = true;
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORED_UNVERIFIED);
    fail_directory_sync = false;
    check_exact(dir, head, "new missing-primary backup");
    check_exact(dir, back, "new missing-primary backup");
    /* Unreadable-primary exchange retains the old file at the archive name. */
    assert(unlinkat(dir, head, 0) == 0);
    write_exact(dir, head, "unreadable test original");
    assert(wiff_recovery_inspect_backup(dir, &set));
    assert(wiff_restore_missing_primary(dir, &set, token) == WIFF_RESTORE_REFUSED);
    char archive[WIFF_RESTORE_NAME_LIMIT];
    const char expected_archive[] = "wiffaltro-recovery-00112233445566778899aabbccddeeff-unreadable.stage";
    write_exact(dir, expected_archive, "unrelated archived file");
    assert(wiff_restore_primary_copy(dir, &set, token, true, archive) == WIFF_RESTORE_REFUSED);
    check_exact(dir, expected_archive, "unrelated archived file");
    check_exact(dir, head, "unreadable test original");
    assert(unlinkat(dir, expected_archive, 0) == 0);
    assert(wiff_restore_primary_copy(dir, &set, token, true, archive) == WIFF_RESTORED);
    assert(strcmp(archive, expected_archive) == 0);
    check_exact(dir, archive, "unreadable test original");
    check_exact(dir, head, "new missing-primary backup");
    check_exact(dir, back, "new missing-primary backup");
    assert(wiff_restore_primary_copy(dir, &set, token, true, archive) == WIFF_RESTORE_REFUSED);
    assert(unlinkat(dir, expected_archive, 0) == 0 && unlinkat(dir, head, 0) == 0);
    write_exact(dir, head, "unreadable original despite sync error");
    assert(wiff_recovery_inspect_backup(dir, &set));
    fail_directory_sync = true;
    assert(wiff_restore_primary_copy(dir, &set, token, true, archive) == WIFF_RESTORED_UNVERIFIED);
    fail_directory_sync = false;
    check_exact(dir, archive, "unreadable original despite sync error");
    check_exact(dir, head, "new missing-primary backup");
    check_exact(dir, back, "new missing-primary backup");
    assert(close(dir) == 0);
    puts("WIFFALTRO_INTERRUPTED_SAVE_FILESYSTEM_PASS");
    return 0;
}
