#ifndef WIFFALTRO_SUCCESSOR_CAREER_COMPAT_STAGE_LINUX_H
#define WIFFALTRO_SUCCESSOR_CAREER_COMPAT_STAGE_LINUX_H

/* Only the existing installed owner can publish this exact disposable copy
 * of the five files the old reader needs. Never alters a committed slot. */
#define COMPAT_STAGE_PREFIX "--doubleheader-d1-compat-stage-v1="
#define COMPAT_PAGES "wiffaltro-installed-dugout-d1-pages-v1"
#define COMPAT_FINAL "doubleheader-d1-v1"
#define STAGE_MEMBERS 5
#define STAGE_TOTAL_CAP (64 * 1024 * 1024)

static bool compat_stage_args(const char *arg, char digest[STAGE_MEMBERS][65]) {
    if (strncmp(arg, COMPAT_STAGE_PREFIX, sizeof COMPAT_STAGE_PREFIX - 1)) return false;
    const char *p = arg + sizeof COMPAT_STAGE_PREFIX - 1;
    if (strlen(p) != STAGE_MEMBERS * 65 - 1) return false;
    for (size_t i = 0; i < STAGE_MEMBERS; ++i) {
        for (size_t n = 0; n < 64; ++n) {
            const char c = p[n];
            if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return false;
        }
        if (i + 1 < STAGE_MEMBERS && p[64] != ':') return false;
        memcpy(digest[i], p, 64);
        digest[i][64] = 0;
        for (size_t before = 0; before < i; ++before)
            if (!strcmp(digest[i],digest[before])) return false;
        if (i + 1 < STAGE_MEMBERS) p += 65;
    }
    return true;
}

static bool compat_copy(int source, int into, const char *name, off_t length) {
    int fd = openat(into, name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0 || length < 1) {
        if (fd >= 0) close(fd);
        return false;
    }
    char buffer[65536];
    off_t total = 0;
    bool ok = true;
    while (ok && total < length) {
        size_t wanted = (size_t)(length - total);
        if (wanted > sizeof buffer) wanted = sizeof buffer;
        ssize_t n = read(source, buffer, wanted);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) {
            ok = false;
            break;
        }
        for (ssize_t i = 0; i < n;) {
            ssize_t wrote = write(fd, buffer+i, (size_t)(n-i));
            if (wrote < 0 && errno == EINTR) continue;
            if (wrote <= 0) { ok = false; break; }
            i += wrote;
        }
        total += n;
    }
    ok = ok && fsync(fd) == 0;
    return close(fd) == 0 && ok;
}

static bool compat_member_stamp(int root, const char *name, struct stat *stamp) {
    return fstatat(root, name, stamp, AT_SYMLINK_NOFOLLOW) == 0 &&
        wiff_recovery_regular(stamp) && stamp->st_size > 0;
}

static bool compat_stage_inspected(int src, const char *name, const struct stat *pin) {
    struct stat current;
    return compat_member_stamp(src, name, &current) && wiff_file_same(&current, pin) &&
        wiff_time_same(current.st_ctim, pin->st_ctim);
}

static int installed_compat_stage(const char *game, const char *profile, const char *arg) {
    char hashes[STAGE_MEMBERS][65], pages[3][70];
    const pid_t owner = getppid();
    if (!compat_stage_args(arg, hashes) || !compat_parent(game, profile, owner) ||
        prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != owner) return 3;
    struct wiff_recovery_set live;
    if (!wiff_recovery_inspect(LOCK_FD, &live) || !live.slots[WIFF_PREVIOUS].present ||
        live.slots[WIFF_SAVE_STAGE].present || live.slots[WIFF_BACKUP_STAGE].present) return 3;
    const int page_src = openat(LOCK_FD, COMPAT_PAGES, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct stat dir;
    if (page_src < 0 || !wiff_recovery_private_dir(page_src, &dir)) return 3;
    const char *names[STAGE_MEMBERS] = {WIFF_RECOVERY_SAVE, WIFF_RECOVERY_SAVE ".bak", pages[0], pages[1], pages[2]};
    const int from[STAGE_MEMBERS] = {LOCK_FD, LOCK_FD, page_src, page_src, page_src};
    int fd[STAGE_MEMBERS];
    struct stat pins[STAGE_MEMBERS];
    uintmax_t total = 0;
    for (size_t i = 0; i < STAGE_MEMBERS; ++i) {
        if (i >= 2 && snprintf(pages[i-2], sizeof pages[0], "%s.json", hashes[i]) != 69) return 3;
        struct stat stamp;
        if (!compat_member_stamp(from[i], names[i], &stamp)) return 3;
        total += (uintmax_t)stamp.st_size;
        if (total > STAGE_TOTAL_CAP) return 3;
        fd[i] = compat_artifact(from[i], names[i], hashes[i], &pins[i]);
        if (fd[i] < 0 || !wiff_file_same(&pins[i], &stamp) ||
            !wiff_time_same(pins[i].st_ctim, stamp.st_ctim)) return 3;
    }
    /* Nothing has changed so far. A declined or stale request leaves
     * even the compatibility directory alone. */
    if (!wiff_recovery_pins(LOCK_FD, &live) || getppid() != owner) return 3;
    if (mkdirat(LOCK_FD, "save-compat", 0700) && errno != EEXIST) return 3;
    int target = openat(LOCK_FD, "save-compat", O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if (target < 0 || !wiff_recovery_private_dir(target, &dir)) return 3;
    struct stat unused;
    if (fstatat(target, COMPAT_FINAL, &unused, AT_SYMLINK_NOFOLLOW) == 0 || errno != ENOENT) return 3;
    unsigned char nonce[16];
    if (getrandom(nonce, sizeof nonce, 0) != (ssize_t)sizeof nonce) return 3;
    char stage[sizeof ".pending-" + 32] = ".pending-";
    const char hex[]="0123456789abcdef";
    for (size_t i = 0; i < sizeof nonce; ++i) {
        stage[9+2*i] = hex[nonce[i] >> 4];
        stage[10+2*i] = hex[nonce[i] & 15];
    }
    if (mkdirat(target, stage, 0700)) return 3;
    int staging = openat(target, stage, O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if (staging < 0 || mkdirat(staging, DATA_LEAF, 0700)) return 3;
    int leaf = openat(staging, DATA_LEAF, O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if (leaf < 0 || mkdirat(leaf, COMPAT_PAGES, 0700)) return 3;
    int page_dest = openat(leaf, COMPAT_PAGES, O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);
    if (page_dest < 0) return 3;
    bool ok = true;
    for (size_t i = 0; ok && i < STAGE_MEMBERS; ++i) {
        int into = i < 2 ? leaf : page_dest;
        if (!compat_copy(fd[i], into, names[i], pins[i].st_size)) { ok = false; break; }
        struct stat copied;
        int probe = compat_artifact(into, names[i], hashes[i], &copied);
        if (probe < 0) ok = false;
        else close(probe);
    }
    ok = ok && fsync(page_dest) == 0 && fsync(leaf) == 0 && fsync(staging) == 0 &&
        wiff_recovery_pins(LOCK_FD, &live) && getppid() == owner;
    for (size_t i = 0; ok && i < STAGE_MEMBERS; ++i) ok = compat_stage_inspected(from[i], names[i], &pins[i]);
    if (ok) ok = renameat2(target, stage, target, COMPAT_FINAL, RENAME_NOREPLACE) == 0;
    if (!ok) {
        /* Remove only our own uncommitted temporaries. Other archive/staged
         * state, including a concurrently published one, is left intact. */
        for (size_t i = 0; i < STAGE_MEMBERS; ++i) unlinkat(i < 2 ? leaf : page_dest, names[i], 0);
        unlinkat(leaf, COMPAT_PAGES, AT_REMOVEDIR);
        unlinkat(staging, DATA_LEAF, AT_REMOVEDIR);
        unlinkat(target, stage, AT_REMOVEDIR);
        return 3;
    }
    if (fsync(target) || fsync(LOCK_FD) || !wiff_recovery_pins(LOCK_FD, &live)) return 6;
    puts("compat archive staged");
    return 0;
}
#endif
