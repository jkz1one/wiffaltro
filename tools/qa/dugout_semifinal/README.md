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

## Sibling, settlement and earned final
Replace only the QA overlay script with `settle_driver.gd.txt`. Enable the
same QA bootstrap (`W1107_MODE=round`) and set `W1116_MODE=settle`; the
input receipt is the exact `SEMI_QA_HELD` JSON from the 4–3 managed win.
Restore both pinned slots into a separate generated profile first. Verify
that the sibling physical result is fixture 31 and that the pending managed
result and historic scores do not change. Settle only through the installed
career controls. Verify every played game's two club rewards, 156 Cash, the
real neutral final awaiting the managed club, and no write on another resume.

To qualify the paid state in a separate process, pass `BRACKET_QA_PAID`
JSON as the expected receipt with `W1116_MODE=cold`. This check does not
play the final or bank a championship. Keep both fixture-specific QA drivers
out of shipped builds.

## Earned neutral final
Use `final_driver.gd.txt` as the QA overlay with `W1107_MODE=round`,
`W1116_MODE=play` and a `BRACKET_QA_PAID` receipt from the verified native
semifinal settlement. The test plays the real neutral Yard Club–Comets final
with existing match input automation. It prints `FINAL_QA_HELD` only after
the stock end-screen save. It then invokes the stock settlement action once,
checks the winner, all 33 game scores and all 66 club rewards, and rejects a
second payout.

Pass the `FINAL_QA_PAID` JSON with `W1116_MODE=cold` into a separate
process to verify both save slots and the available season-close action. A
ready season-close action does not qualify the close, the title fold or the
next tier. A test interrupted after a save must inspect the two slots; do not
replay a final whose score has already been committed.

## Championship close and D1 availability
Use `close_driver.gd.txt` in the QA overlay with `W1107_MODE=round` and
`W1116_MODE=close`. Supply the exact `FINAL_QA_PAID` JSON from the installed
6–2 championship, not a score fixture. The actual Close Completed Season
confirmation must be cancelable without revision changes. Confirm once to
bank 211 Club Credits and open the eligible D1 entry; a second confirmation
must not write or award anything. Preserve every completed score and payout.
Cold mode consumes `CLOSE_QA_BANKED` as its receipt. This tests D1
availability, not starting or playing the D1 draft.

## Earned D1 draft birth
Test with `d1_birth_driver.gd.txt`, `W1107_MODE=round`, `W1116_MODE=birth`
and the exact independently backed `CLOSE_QA_BANKED` receipt. The real menu
and confirmation must start a fresh D1 draft with 211 Club Credits, zero
Season Cash, no new picks, and a single archive page for the closed Base
season. Cancelling or confirming twice must not change the committed slots.

Cold mode consumes `BIRTH_QA_DRAFT`. Wait for the strict installed reader
before checking draft offers; its timing is separate from hot birth. The
`missing` mode uses the same receipt on an isolated copy with only the
required archive page removed. It must refuse without replacing either
slot. Never remove a page from the origin or restored working copy.
