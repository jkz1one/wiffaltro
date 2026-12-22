#ifndef WIFFALTRO_CAREER_RECOVERY_COMMAND_H
#define WIFFALTRO_CAREER_RECOVERY_COMMAND_H

#define WIFF_RECOVERY_REPLY 1024

/* Only the native writer owning this exact private root may call the
   fixed filesystem commands. The game still validates the save. */
int wiff_career_recovery(int root, const char *command, char out[WIFF_RECOVERY_REPLY]);

#endif
