# Earned Dugout D1 ordinary regular fixture
Use the pinned Linux career qualification overlay and an independently
staged synthetic save, never an actual player's profile. Substitute
this test-only driver for the overlay's `cp1122.gd`; leave native owner
and worker checks unchanged. Do not distribute the overlay.

Set `W1122_MODE=play` and `W1122_EXPECT` to a JSON record with both exact
slot SHA-256s in `slots`, `round_index` (number of paid rounds, 2–8), the
exact prior `scores` list of [fixture, away, home], and remaining `cash`.
This specific earned lineage keeps its Base page, four drafted players,
Indy Shaw's paid Pitching 3, and 211 Club Credits. No input data is used
to change gameplay or synthesize results.

The driver opens the saved career, chooses the actual scheduled fixture,
plays through normal controls and saves through the real end screen.
It asserts the old scores and rewards stay exact and the new game
is held and unpaid. Back up that exact head and its actual previous
slot with the required archived page.

Set `W1122_MODE=held` and use the new both-slot pins and original
`round_index`, `scores`, `cash`, and `managed` away/home score pair from
the emitted receipt. Use a fresh isolated restoration. Continue must
not write either authoritative slot or change the required archive.
This does not certify the last regular round, playoffs, or Mac.

`settle` consumes that exact held receipt after strict verification
has generated the local quick Continue checkpoint in the same isolated
profile. Use the two live CPU controls and the player's actual settlement
control. Each successful write must refresh quick Continue. Verify the
resulting score order, both teams' awards for every game, and one earned
payout; duplicate settlement writes nothing.

`paid` takes the new slot hashes, `round_index` after payment, exact
`scores` and `cash` from the emitted paid receipt. It verifies the save
without starting another fixture. This same data can be used for `play`
when the next ordinary round falls within its scope.
