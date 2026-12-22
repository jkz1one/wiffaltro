/* CI-only read-only check: which process holds the actual Career writer? */
#define _DARWIN_C_SOURCE
#include <fcntl.h>
#include <libproc.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc != 3 || argv[1][0] != '/' || argv[2][0] != '/') return 2;
    int root = open(argv[1], O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (root < 0) return 3;
    struct stat dir;
    if (fstat(root,&dir) || dir.st_uid != geteuid() || (dir.st_mode & 07777) != 0700) return 3;
    int lease = openat(root,"career-writer.lease",O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    close(root);
    if (lease < 0) return 3;
    struct stat slot;
    struct flock query = {.l_type=F_RDLCK,.l_whence=SEEK_SET};
    int valid = fstat(lease,&slot)==0 && S_ISREG(slot.st_mode) && slot.st_uid==geteuid() &&
        slot.st_nlink==1 && slot.st_size==0 && (slot.st_mode & 07777)==0600 &&
        fcntl(lease,F_GETLK,&query)==0 && query.l_type==F_WRLCK && query.l_pid>1;
    close(lease);
    if (!valid) return 3;
    struct stat expected, owner;
    char resolved[PROC_PIDPATHINFO_MAXSIZE]={0};
    if (proc_pidpath(query.l_pid,resolved,(uint32_t)sizeof resolved)<=0 ||
        lstat(argv[2],&expected) || lstat(resolved,&owner) ||
        !S_ISREG(expected.st_mode) || expected.st_dev!=owner.st_dev || expected.st_ino!=owner.st_ino) return 4;
    printf("%d\n",(int)query.l_pid);
    return 0;
}
