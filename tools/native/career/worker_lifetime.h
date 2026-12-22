#ifndef WIFFALTRO_CAREER_WORKER_LIFETIME_H
#define WIFFALTRO_CAREER_WORKER_LIFETIME_H

/* For the authenticated read-only worker only, called on the main thread. */
int wiff_career_worker_watch(int root);
void wiff_career_worker_unwatch(void);

#endif
