# Installed ordinary CPU cancellation and resumed payout

Use the native Linux Forward qualification launcher and a newly isolated
profile as documented in `../installed_unfinished_exit/`. The QA overlay
changes only the private bootstrap tail and adds the headless fixed-step
launch flags. Admission and source-file checks stay intact. Do not ship
the overlays or commit any fixture archives.

- With the exact generated 8–5 managed hold and its previous slot, use
  `cancel.gd.txt` as the bootstrap driver under `native-ordinary-cpu-cancel`.
  Resume the real first CPU game, cancel after a pitch, then resume and
  retain exactly one result while preserving the managed report and 0 Cash.
  Require both `ORDINARY_CPU_CANCEL_PASS` and `ORDINARY_CPU_REISSUE_PASS`.
- With the verified resulting pair, use `settle.gd.txt` in a separately
  isolated `native-ordinary-cpu-settle` profile. Set
  `WIFFALTRO_ORDINARY_SETTLE_QA=cpu2` and require
  `ORDINARY_CPU2_HELD_PASS`. The first two games are never replayed.
- Audit and verify that generated two-CPU pair before using `settle` with
  `WIFFALTRO_ORDINARY_HELD_PIN`. Require one award per team per game and a
  single managed payout. The second Settle must do nothing. Archive and
  verify the exact paid pair before `cold`, adding
  `WIFFALTRO_ORDINARY_PAID_PIN`. Compare both slot hashes after fresh
  Continue. Both driver modes require the same generated seed and true
  retained report lineage.

These checks exercise installed headless Standard, not other runners,
a human visual test, or the Mac build.
