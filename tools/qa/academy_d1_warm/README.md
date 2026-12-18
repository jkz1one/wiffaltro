# Academy D1 process-warm verified state (Linux QA)

Use an exact Linux Forward QA export with the provided launch body and the
fixed worker dispatch. Supply the verified generated
`academy-d1-native-test-frame.json` in a new private data root named
`wiffaltro-academy-d1-warm.*`. Never use a player profile.

First strictly verify the exact completed 33-game history. Then request two
native detached copies of the retained verified state. Check the runner-up,
all scores and 180 Cash; mutate one copy and verify that neither the other
copy nor the retained history changed. Wrong revision and predecessor pin
or missing verification must give no retained state.

Observed: `ACADEMY_D1_WARM_PASS`, strict first proof 193.711 seconds, two
process-warm copies together 670 ms. These are isolated QA timings for the
strict proof and copies only, not for installing, restarting or loading into
a playable Career game. No games were played and no Career slot was written.
