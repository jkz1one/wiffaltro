# Standard Base: continued play under exact historical rules

This qualification uses only the generated CP1080 scenario on Linux. Do
not use a player's profile. The stock build still does not admit this
save; a compatibility or migration path is not implemented here.

1. Follow [the exact historical context setup](LEGACY_CONTEXT_QA.md): pinned
   source `1d0b253c29864a1481d46a404ff58931b3fe5ddc`, Godot 4.6.3, and the
   independently checked `eb765c700a27c3a2df665d1486f84f2298740c17` rule
   resource. Retain normal native worker routing and fixed-step Linux QA.
2. Stage an independently verified copy of both generated CP1080 slots in a
   private XDG data root under `/tmp/wiffaltro-standard-next-play.*`.
   Use `legacy_next_game_driver.gd.txt` as the isolated bootstrap launch
   body and set `WIFFALTRO_QA_STANDARD_NEXT_PLAY=generated-copy-only`.
   The normal Continue and Play Next Game controls lead to a real managed
   Game 2. The test writes only the held result; the original three scores
   and 6 Season Cash stay unchanged. Verify a private backup of both slots
   before resuming; do not replay the held game.
3. For a fresh-process check, use `legacy_next_settlement_driver.gd.txt`
   and `WIFFALTRO_QA_STANDARD_NEXT_PLAY=held-generated-copy`. The driver
   accepts only the exact independently verified held revision it pins.
   It must reopen without writes, checkpoint each CPU game without payout,
   and then pay once. Check the final score set and reward ledger against
   both CPU reports and the managed hold. Do not publish generated saves.

## Observed

Managed fixture 3 finished 3–7 (away/home) and wrote its held result in
0.961 s. A new process reopened it in 0.928 s before starting CPUs. All
six scores were retained after settlement:
`[[0,3,6],[1,8,7],[2,4,3],[3,3,7],[4,6,3],[5,9,4]]`. The balance
increased once from 6 to 24 Season Cash. Held and paid pairs were
independently checked and backed up with the older catalog and prior
reports unchanged.

These are isolated native QA observations, not stock migration, a cold
reopening of the final paid revision, or Mac validation. Do not apply the
old rule resource to stock builds or rewrite a save's gameplay identity.
