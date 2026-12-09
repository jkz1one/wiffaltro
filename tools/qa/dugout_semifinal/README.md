# Installed Dugout Base semifinal checkpoint
This is a headless Linux engineering test. It is not mounted by the stock
build. Use an owner-approved disposable generated native-career profile that
has earned the fourth seed. Put the driver in the engineering QA bootstrap
overlay described by the adjacent Dugout regular-round test. Inspect exported
pack contents against the prior audited overlay: only the QA script may differ.
Do not point the launcher at a player profile or pass synthetic scores to a
save method.

Set `W1107_MODE=round` to enable the existing QA bootstrap in both processes.
Set `W1116_MODE=play` with `W1116_EXPECT` set to the prior verified
regular-round QA JSON receipt (round 10, 30 score pairs, 138 Cash, both full
slot hashes, and the earned semifinal terminal description). Use the stock
Play Next Game action and existing MatchAutomation input in actual fixture 30.
The expected seed order is Rivets, Switches, Comets, Yard Club. The test
checks the live roster roles and prior earned Fielding upgrade, waits for the
real end screen and invokes the native save control once. A successful run
writes exactly one save revision and prints `SEMI_QA_HELD`. It does not
advance CPU games, pay rewards, close a season or unlock a difficulty.

With `W1116_MODE=cold`, set `W1116_EXPECT` to the held receipt. Reopen both
exact slots through the stock Continue button in a new process. The managed
score must remain held, the 30 regular scores and all six clubs' ledgers must
agree, and the next player action must be Resume Saved Round, not Play Next
Game. Missing or wrong pins must refuse before accessing any career actions.

This fixture-specific test does not qualify another playoff bracket, the
Mac build, or rendered play. No save, cache or report belongs in Git.
