# Native Career record-lease feasibility

The installed Linux Career uses a private directory flock and procfs to
check the owning PID. This test-only probe checks the POSIX record-lock
alternative for the Mac port using the shared native lease core: a separate read-only process asks the kernel
which process holds the writer lease, without reading a persisted PID or
getting a writable lease descriptor.

```sh
scratch=$(mktemp -d)
cc -std=c11 -pedantic -Wall -Wextra -Werror -O2 \
  tools/qa/career_record_lease/probe.c tools/native/career/record_lease.c -o "$scratch/probe"
"$scratch/probe"
```

The probe creates one temporary empty sentinel in a private directory. A real
exec worker sees the correct parent PID and no owner descriptor. An unrelated
parent cannot admit its worker, a second writer is refused, and killing the
simulated owner releases the lease. A symlink sentinel is refused. No app,
save data, or production configuration is read or changed. The native core
is not yet wired into either packaged game.

Record locks are process-scoped. The eventual owner must not open and close
another descriptor to the same inode while the lease is held; only separate
readers should run `F_GETLK`. A production port still needs one fixed private
profile, approved packaged worker routing, liveness checks during the job,
and real Mac validation. Do not substitute this probe for those checks or
adapt existing saves to match it.

Reference: [Apple fcntl(2) manual](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fcntl.2.html).
