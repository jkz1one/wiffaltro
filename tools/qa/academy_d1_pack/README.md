# Academy D1 development pack checkpoint (Linux QA)

Use the exact candidate files in the Linux Forward QA export. Keep fixed
worker dispatch and substitute the provided launch body. Copy the verified
generated `academy-d1-two-rounds-qa.json` to a fresh private data root named
`/tmp/wiffaltro-academy-d1-pack.*`; never use an original player profile.

The first native paid round supplies 18 Season Cash. No games are rerun.
Open the authored shop and purchase its fixed reveal once. The 12-Cash
debit leaves 6. Select an eligible upgrade and reconstruct the version-5
frame with its remaining choice. Assert Play stays blocked, the used card
cannot be picked twice, and both legitimate branches (different second
card, or explicit skip without refund) reconstruct with their exact
effects and make the next matchup ready.

Expected `ACADEMY_D1_PACK_PASS pack_cost=12 cash=6 two_picks skip play_ready no_gameplay no_write`.
This tests native rules and encoded continuation, not a player-facing Shop
window or a real Career save. The probe does not write a slot or grant a title.
