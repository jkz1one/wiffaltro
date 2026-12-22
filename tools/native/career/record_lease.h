#ifndef WIFFALTRO_CAREER_RECORD_LEASE_H
#define WIFFALTRO_CAREER_RECORD_LEASE_H

/* One POSIX writer lease per owner process. Caller selects and pins the
   platform's private Career directory; these functions never open a save. */
int wiff_career_lease_acquire(int root);
int wiff_career_lease_held(int root);
void wiff_career_lease_release(void);

/* Read-only check, valid only in a separate worker process. */
int wiff_career_lease_parent_alive(int root);

#endif
