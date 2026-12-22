/* Linux subreaper is only for observing the portable worker exit. */
#define _GNU_SOURCE
#include "../../native/career/record_lease.h"
#include "../../native/career/worker_lifetime.h"
#include <assert.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

int main(int argc,char **argv) {
    if (argc==4 && argv[1][0]=='w') {
        int root=atoi(argv[2]), ready=atoi(argv[3]);
        if (!wiff_career_worker_watch(root)) return 4;
        pid_t pid=getpid();
        if (write(ready,&pid,sizeof pid)!=sizeof pid) return 5;
        close(ready);
        close(root);
        for (;;) pause();
    }
    char path[]="/tmp/wiff-worker-lifetime-XXXXXX";
    assert(mkdtemp(path));
    int root=open(path,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    assert(root>=0 && prctl(PR_SET_CHILD_SUBREAPER,1)==0);
    int ready[2];
    assert(pipe(ready)==0);
    pid_t owner=fork();
    assert(owner>=0);
    if (!owner) {
        close(ready[0]);
        assert(wiff_career_lease_acquire(root));
        pid_t worker=fork();
        assert(worker>=0);
        if (!worker) {
            /* Production is an exec worker. Replace inherited test-only
               process storage by exec before trying the read-only role. */
            char descriptor[32], notice[32];
            snprintf(descriptor,sizeof descriptor,"%d",root);
            snprintf(notice,sizeof notice,"%d",ready[1]);
            assert(fcntl(root,F_SETFD,0)==0);
            execl("/proc/self/exe","wiff-worker-lifetime","worker",descriptor,notice,NULL);
            _exit(5);
        }
        close(ready[1]);
        for (;;) pause();
    }
    close(ready[1]);
    struct pollfd p={.fd=ready[0],.events=POLLIN};
    pid_t worker=0;
    int armed=poll(&p,1,3000)>0 && read(ready[0],&worker,sizeof worker)==sizeof worker && worker>1;
    close(ready[0]);
    int status=0;
    assert(kill(owner,SIGKILL)==0 && waitpid(owner,&status,0)==owner);
    assert(armed);
    pid_t finished=0;
    for (unsigned int i=0;i<200 && !finished;i++) {
        finished=waitpid(worker,&status,WNOHANG);
        if (!finished) nanosleep(&(struct timespec){.tv_nsec=10000000},NULL);
    }
    if (!finished) {
        kill(worker,SIGKILL);
        waitpid(worker,&status,0);
    }
    assert(finished==worker && WIFEXITED(status) && WEXITSTATUS(status)==3);
    assert(wiff_career_lease_acquire(root));
    wiff_career_lease_release();
    assert(unlinkat(root,"career-writer.lease",0)==0 && close(root)==0 && rmdir(path)==0);
    puts("CAREER_WORKER_OWNER_LOSS_PASS");
    return 0;
}
