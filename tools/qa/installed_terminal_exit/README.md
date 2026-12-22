# Installed completed-match exit guard

Use only the exact generated Standard draft and previous slot named by
the driver, not a player profile. Follow the same installed QA launcher
setup as `../installed_unfinished_exit/` with this separate bootstrap tail,
a new private `native-terminal-exit-qa` profile, and the native admission
and lock still in force. Neither driver nor launcher override ships.

Set `WIFFALTRO_ISOLATED_TEST=1` and `WIFFALTRO_TERMINAL_EXIT_QA=guard`.
This mode actually plays the previously uncompleted match. With the final
score on screen, Leave and Quit must do nothing to the match or slots.
Then the normal Save action preserves the managed report and rotates the
prior slot without paying the game. Expect `INSTALLED_TERMINAL_EXIT_GUARD_PASS`.
An exact generated report is retained before the guard is checked; do not
rerun `guard` after obtaining it.

Cold mode uses a new process with `WIFFALTRO_TERMINAL_EXIT_QA=cold` and
`WIFFALTRO_TERMINAL_HOLD_PIN` set to the independently verified held-primary
digest. Expect `INSTALLED_TERMINAL_EXIT_COLD_PASS` and compare both slot
hashes after exit. No CPU fixtures, rewards, Mac, or rendered interaction
are qualified by this test.
