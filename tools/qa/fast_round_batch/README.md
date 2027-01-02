# One-click round continuation
A player-facing FINISH ROUND button sequences only the exact next CPU
or round payout action already exposed by the native menu. It does not
supply scores, grant a title, spend Cash, bank seasons, change the
managed match or grant Store write authority. It stops on a stale
or unchanged revision, an ambiguous next action, a cancellation, an
unavailable/retained write, a managed game, or the bounded step limit.
Manual next-game and payout controls remain accessible for interrupted
rounds. STOP AFTER CURRENT GAME prevents more work without discarding
a native result currently being written.

Compile/run the probe as a normal scene in a disposable source project,
with `WIFFALTRO_ISOLATED_TEST=1` and a generated data root containing
`wiffaltro-fast-round-batch.`. It runs the actual App/menu controller
with synthetic revision callbacks, never writes Career data, and
tests one click → 3 revisions, no managed next game, unchanged revision
refusal, stop after one in flight, ambiguous and stale render refusal,
and progress text on the actual statistical runner without a lab.
Exit 0 and all four probe markers observed on Godot 4.6.3 Linux.
This is controlled UI orchestration proof; actual installed one-click
round, cold reopening and Mac presentation require separate checks.
