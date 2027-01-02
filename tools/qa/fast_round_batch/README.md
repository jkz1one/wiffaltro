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

## Native installed qualification at c33bcb7
`native_entry.gd.txt` is the exact QA-only bootstrap, not production code.
It requires the native Forward launcher lease, Linux, a disposable data
root, and the explicit synthetic marker. Use the separately verified prior
synthetic Round 1 slot pair and witness, never an original player save.
The reviewed stock pack and QA single-bootstrap delta both passed the
mount audit (3135 mounted sources). The launcher fixed-frame patch is
`tools/qa/current_earned_career/fixed_frame_launcher.patch`.

The normal managed Round 2 completed 7–1 (away/home), then its actual
Save control retained the unpaid score. One press of FINISH ROUND ran
both statistical CPU games and paid exactly once. Total click-to-paid
22.495s, first and second report ready at 2.223s and 9.535s. Prior three
scores remained identical; six total scores, all six clubs played two
games, six wins/losses and balanced runs; Season Cash 24. Repeated
settlement did not write or pay again. Fresh normal Continue 4.101s
restored the exact two slots and standings with no writes. This is
Linux native synthetic Career evidence, not a genuine title, Mac
performance or proof of every league/difficulty path.
