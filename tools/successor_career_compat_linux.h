#ifndef WIFFALTRO_SUCCESSOR_CAREER_COMPAT_LINUX_H
#define WIFFALTRO_SUCCESSOR_CAREER_COMPAT_LINUX_H

/* Optional Linux release handoff. The current game's signed-pair gate must
 * supply the measured old artifact digests. This helper independently
 * measures the same open files, then invokes only the old read protocol. */
#include <openssl/evp.h>
#include <sys/wait.h>

#define COMPAT_PREFIX "--doubleheader-d1-compat-read-v1="
#define COMPAT_LAYOUT "save-compat/doubleheader-d1-v1"
#define COMPAT_READER "--dugout-d1-read-v1="
#define COMPAT_HASH 64
#define COMPAT_MAX_ARTIFACT (UINT64_C(2) * 1024 * 1024 * 1024)

static bool compat_ticket(const char *encoded, size_t length) {
    static const char *const keys[] = {"{\"nonce\":\"", "\",\"page\":\"", "\",\"revision\":\""};
    unsigned char decoded[330], canonical[444];
    const int count = EVP_DecodeBlock(decoded, (const unsigned char *)encoded, (int)length);
    if (count <= 0) return false;
    const size_t padding = encoded[length-1] == '=' ? (encoded[length-2] == '=' ? 2 : 1) : 0;
    const size_t used = (size_t)count - padding;
    if (EVP_EncodeBlock(canonical, decoded, (int)used) != (int)length ||
        memcmp(canonical, encoded, length)) return false;
    size_t cursor = 0;
    for (size_t i = 0; i < 3; ++i) {
        const size_t key = strlen(keys[i]);
        if (cursor + key + COMPAT_HASH > used || memcmp(decoded + cursor, keys[i], key)) return false;
        cursor += key;
        for (size_t j = 0; j < COMPAT_HASH; ++j) {
            const unsigned char digit = decoded[cursor++];
            if (!((digit >= '0' && digit <= '9') || (digit >= 'a' && digit <= 'f'))) return false;
        }
    }
    return cursor + 2 == used && decoded[cursor] == '"' && decoded[cursor+1] == '}';
}

static bool compat_args(const char *argument, char hashes[3][COMPAT_HASH+1], char job[481]) {
    if (strncmp(argument, COMPAT_PREFIX, sizeof COMPAT_PREFIX - 1)) return false;
    const char *cursor = argument + sizeof COMPAT_PREFIX - 1;
    if (strlen(cursor) <= 3 * (COMPAT_HASH + 1) ||
        strlen(cursor) > 3 * (COMPAT_HASH + 1) + 440) return false;
    for (size_t i = 0; i < 3; ++i) {
        for (size_t pos = 0; pos < COMPAT_HASH; ++pos)
            if (!strchr("0123456789abcdef", cursor[pos])) return false;
        if (cursor[COMPAT_HASH] != ':') return false;
        memcpy(hashes[i], cursor, COMPAT_HASH);
        hashes[i][COMPAT_HASH] = '\0';
        cursor += COMPAT_HASH + 1;
    }
    const size_t length = strlen(cursor);
    if (length < 4 || length % 4) return false;
    size_t data = strspn(cursor, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/");
    if (data < length - 2 || strspn(cursor + data, "=") != length - data ||
        !compat_ticket(cursor, length)) return false;
    const int n = snprintf(job, 481, "%s%s", COMPAT_READER, cursor);
    return n > 0 && n < 481;
}

static int compat_directory(int root, const char *first, const char *second) {
    int middle = openat(root, first, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (middle < 0) return -1;
    int directory = openat(middle, second, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    close(middle);
    return directory;
}

static int compat_artifact(int dir, const char *name, const char *digest, struct stat *pin) {
    int fd = openat(dir, name, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return -1;
    struct stat before, after;
    if (fstat(fd, &before) || !S_ISREG(before.st_mode) || before.st_size <= 0 ||
        (uintmax_t)before.st_size > COMPAT_MAX_ARTIFACT || (before.st_mode & 0022) ||
        (before.st_uid != geteuid() && before.st_uid != 0)) {
        close(fd);
        return -1;
    }
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    unsigned char bytes[65536], hash[32];
    unsigned int size = 0;
    off_t total = 0;
    bool ok = ctx && EVP_DigestInit_ex(ctx, EVP_sha256(), NULL) == 1;
    while (ok && total < before.st_size) {
        size_t want = (size_t)(before.st_size - total);
        if (want > sizeof bytes) want = sizeof bytes;
        const ssize_t n = read(fd, bytes, want);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0 || EVP_DigestUpdate(ctx, bytes, (size_t)n) != 1) ok = false;
        else total += n;
    }
    ok = ok && EVP_DigestFinal_ex(ctx, hash, &size) == 1 && size == sizeof hash &&
        fstat(fd, &after) == 0 && wiff_file_same(&before, &after) &&
        wiff_time_same(before.st_ctim, after.st_ctim) && lseek(fd, 0, SEEK_SET) == 0;
    EVP_MD_CTX_free(ctx);
    const char hex[] = "0123456789abcdef";
    for (size_t i = 0; ok && i < sizeof hash; ++i)
        ok = digest[i*2] == hex[hash[i] >> 4] && digest[i*2+1] == hex[hash[i] & 15];
    if (!ok) {
        close(fd);
        return -1;
    }
    *pin = before;
    return fd;
}

static bool compat_same_directory(int fd, const char *path) {
    struct stat actual, by_name;
    return fstat(fd, &actual) == 0 && lstat(path, &by_name) == 0 && S_ISDIR(by_name.st_mode) &&
        actual.st_dev == by_name.st_dev && actual.st_ino == by_name.st_ino;
}

/* Stock export disables --main-pack. Its only supported load is its
 * named sibling PCK. Pin the fixed folder and members at both edges of the
 * native read. The in-process reader must discard output on any nonzero exit. */
static bool compat_install_pins(int dir, const char *location, const struct stat *original,
                                const struct stat assets[3]) {
    static const char *const files[] = {"Wiffaltro.x86_64", "Wiffaltro.pck", "Wiffaltro"};
    struct stat now;
    if (!compat_same_directory(dir, location) || fstat(dir, &now) || (now.st_mode & 0022) ||
        (now.st_uid != geteuid() && now.st_uid != 0) || !wiff_file_same(&now, original) ||
        !wiff_time_same(now.st_ctim, original->st_ctim)) return false;
    for (size_t i = 0; i < 3; ++i)
        if (fstatat(dir, files[i], &now, AT_SYMLINK_NOFOLLOW) ||
            !wiff_file_same(&now, &assets[i]) || !wiff_time_same(now.st_ctim, assets[i].st_ctim))
            return false;
    return true;
}

static bool compat_parent(const char *game, const char *profile, pid_t parent) {
    char executable[64];
    const int n = snprintf(executable, sizeof executable, "/proc/%ld/exe", (long)parent);
    struct stat caller, packaged;
    return n > 0 && (size_t)n < sizeof executable && parent_holds_lock(parent, profile) &&
        stat(executable, &caller) == 0 && lstat(game, &packaged) == 0 && S_ISREG(packaged.st_mode) &&
        caller.st_dev == packaged.st_dev && caller.st_ino == packaged.st_ino;
}

static int installed_compat_read(const char *game, const char *profile, const char *argument) {
    char hashes[3][COMPAT_HASH+1], job[481];
    const pid_t owner = getppid();
    if (!compat_args(argument, hashes, job) || !compat_parent(game, profile, owner) ||
        prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != owner) return 3;

    /* Open both fixed destinations while holding the inherited profile
     * directory description. No external paths are accepted or created. */
    char install[PATH_MAX], package[PATH_MAX], archive_root[PATH_MAX], leaf_path[PATH_MAX];
    const char *slash = strrchr(game, '/');
    if (!slash || slash == game || (size_t)(slash-game) >= sizeof install) return 3;
    memcpy(install, game, (size_t)(slash-game));
    install[slash-game] = '\0';
    int len = snprintf(package, sizeof package, "%s/%s", install, COMPAT_LAYOUT);
    if (len <= 0 || (size_t)len >= sizeof package) return 3;
    len = snprintf(archive_root, sizeof archive_root, "%s/%s", profile, COMPAT_LAYOUT);
    if (len <= 0 || (size_t)len >= sizeof archive_root) return 3;
    len = snprintf(leaf_path, sizeof leaf_path, "%s/%s", archive_root, DATA_LEAF);
    if (len <= 0 || (size_t)len >= sizeof leaf_path) return 3;
    const int install_fd = open(install, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    const int artifacts = compat_directory(install_fd, "save-compat", "doubleheader-d1-v1");
    const int archive = compat_directory(LOCK_FD, "save-compat", "doubleheader-d1-v1");
    if (artifacts < 0 || archive < 0) return 3;
    struct stat private_root, install_pin, asset_pins[3];
    if (fstat(artifacts, &install_pin) || (install_pin.st_mode & 0022) ||
        (install_pin.st_uid != geteuid() && install_pin.st_uid != 0)) return 3;
    if (!wiff_recovery_private_dir(archive, &private_root) || !compat_same_directory(archive, archive_root)) return 3;
    const int leaf = openat(archive, DATA_LEAF, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct wiff_recovery_set slots;
    if (leaf < 0 || flock(leaf, LOCK_EX | LOCK_NB) || !wiff_recovery_inspect(leaf, &slots) ||
        !slots.slots[WIFF_PREVIOUS].present || slots.slots[WIFF_SAVE_STAGE].present ||
        slots.slots[WIFF_BACKUP_STAGE].present || !compat_same_directory(leaf, leaf_path)) return 3;
    const int engine = compat_artifact(artifacts, "Wiffaltro.x86_64", hashes[0], &asset_pins[0]);
    const int pack = compat_artifact(artifacts, "Wiffaltro.pck", hashes[1], &asset_pins[1]);
    const int launcher = compat_artifact(artifacts, "Wiffaltro", hashes[2], &asset_pins[2]);
    if (engine < 0 || pack < 0 || launcher < 0 || getppid() != owner ||
        !wiff_recovery_pins(leaf, &slots) || !compat_same_directory(leaf, leaf_path) ||
        !compat_install_pins(artifacts, package, &install_pin, asset_pins)) return 3;

    /* The legacy worker sees an archive lock held by this process, not the
     * live owner's lock. Execute the measured engine descriptor. */
    if (dup2(leaf, LOCK_FD) != LOCK_FD || setenv("XDG_DATA_HOME", archive_root, 1)) return 3;
    close(leaf);
    const pid_t supervisor = getpid();
    const pid_t child = fork();
    if (child == 0) {
        if (prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != supervisor ||
            close(LOCK_FD) || !compat_install_pins(artifacts, package, &install_pin, asset_pins)) _exit(3);
        char *const args[] = {"Wiffaltro.x86_64", "--headless", "--fixed-fps", "60",
                             "--", job, NULL};
        fexecve(engine, args, environ);
        _exit(4);
    }
    if (child < 0) return 3;
    int status;
    while (waitpid(child, &status, 0) < 0) if (errno != EINTR) return 3;
    if (getppid() != owner || !wiff_recovery_pins(LOCK_FD, &slots) ||
        !compat_same_directory(LOCK_FD, leaf_path) ||
        !compat_install_pins(artifacts, package, &install_pin, asset_pins)) return 3;
    return WIFEXITED(status) ? WEXITSTATUS(status) : 3;
}
#ifdef WIFFALTRO_STANDARD_COMPAT_OPEN
#ifndef WIFFALTRO_STANDARD_COMPAT_STAGE
#error "Standard compatibility launch also requires the protected staging feature"
#endif
#ifndef WIFFALTRO_STANDARD_ENGINE_SHA
#error "Pin the exact bundled Standard engine, pack and launcher artifacts"
#endif
#define STANDARD_OPEN_ARG "--standard-base-compat-open-v1"
#define STANDARD_OPEN_CHECK_ARG "--standard-base-compat-open-check-v1"
#define STANDARD_COMPAT_LAYOUT "save-compat/standard-base-v1"
_Static_assert(sizeof WIFFALTRO_STANDARD_ENGINE_SHA == 65 &&
               sizeof WIFFALTRO_STANDARD_PACK_SHA == 65 &&
               sizeof WIFFALTRO_STANDARD_LAUNCHER_SHA == 65, "Expected packaged SHA-256 strings");

/* A launch is separate from staging. The original owner lock stays with the
 * current game; only the fixed staged directory is passed to the companion.
 * The companion acquires its own slot lock and validates its own save dialect.
 * No caller-supplied paths, catalog identifiers or artifact hashes enter here. */
static int installed_standard_compat_open(const char *game, const char *profile, bool check) {
    const pid_t owner = getppid();
    if (!compat_parent(game, profile, owner) ||
        prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != owner) return 3;

    char install[PATH_MAX], package[PATH_MAX], archive_root[PATH_MAX], leaf_path[PATH_MAX];
    const char *slash = strrchr(game, '/');
    if (!slash || slash == game || (size_t)(slash-game) >= sizeof install) return 3;
    memcpy(install, game, (size_t)(slash-game));
    install[slash-game] = '\0';
    int len = snprintf(package, sizeof package, "%s/%s", install, STANDARD_COMPAT_LAYOUT);
    if (len <= 0 || (size_t)len >= sizeof package) return 3;
    len = snprintf(archive_root, sizeof archive_root, "%s/%s", profile, STANDARD_COMPAT_LAYOUT);
    if (len <= 0 || (size_t)len >= sizeof archive_root) return 3;
    len = snprintf(leaf_path, sizeof leaf_path, "%s/%s", archive_root, DATA_LEAF);
    if (len <= 0 || (size_t)len >= sizeof leaf_path) return 3;

    int install_fd = open(install, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    int artifacts = compat_directory(install_fd, "save-compat", "standard-base-v1");
    int archive = compat_directory(LOCK_FD, "save-compat", "standard-base-v1");
    struct stat pin, private_root, assets[3];
    if (artifacts < 0 || archive < 0 || fstat(artifacts, &pin) ||
        (pin.st_mode & 0022) || (pin.st_uid != geteuid() && pin.st_uid != 0) ||
        !wiff_recovery_private_dir(archive, &private_root) ||
        !compat_same_directory(archive, archive_root)) return 3;
    int leaf = openat(archive, DATA_LEAF, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    struct wiff_recovery_set slots;
    if (leaf < 0 || flock(leaf, LOCK_EX | LOCK_NB) || !wiff_recovery_inspect(leaf, &slots) ||
        !slots.slots[WIFF_PRIMARY].present || !slots.slots[WIFF_PREVIOUS].present ||
        slots.slots[WIFF_SAVE_STAGE].present || slots.slots[WIFF_BACKUP_STAGE].present ||
        !compat_same_directory(leaf, leaf_path)) return 3;

    int engine = compat_artifact(artifacts, "Wiffaltro.x86_64", WIFFALTRO_STANDARD_ENGINE_SHA, &assets[0]);
    int pack = compat_artifact(artifacts, "Wiffaltro.pck", WIFFALTRO_STANDARD_PACK_SHA, &assets[1]);
    int launcher = compat_artifact(artifacts, "Wiffaltro", WIFFALTRO_STANDARD_LAUNCHER_SHA, &assets[2]);
    if (engine < 0 || pack < 0 || launcher < 0 || getppid() != owner ||
        !wiff_recovery_pins(leaf, &slots) || !compat_same_directory(leaf, leaf_path) ||
        !compat_install_pins(artifacts, package, &pin, assets)) return 3;
    if (check) {
        puts("standard compatibility package ready");
        return 0;
    }

    /* The pinned companion is an independent foreground game after launch.
     * Dropping the inherited reference does not unlock the original owner.
     * It deliberately receives no forwarded launch arguments. */
    if (setenv("XDG_DATA_HOME", archive_root, 1) || getppid() != owner ||
        !compat_parent(game, profile, owner) || close(LOCK_FD) ||
        close(leaf) || prctl(PR_SET_PDEATHSIG, 0)) return 3;
    char * const child_args[] = {"Wiffaltro", NULL};
    fexecve(launcher, child_args, environ);
    return 4;
}
#endif

#endif
