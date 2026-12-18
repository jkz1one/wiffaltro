# Academy D1 managed postseason (Linux QA)

Use the exact candidate files in the Linux Forward QA export and the
provided driver as launch body. Keep fixed worker dispatch. Place the
verified synthetic regular-season report files in a fresh private data root
named `wiffaltro-academy-d1-postseason.*`, never a player profile. Run
headless at fixed 60 fps.

The driver reconstructs the 30 regular results from exact recorded inputs
without playing them again. It then plays Yard Club's seeded semifinal and
the sibling CPU game. A managed final is physically played only if the club
qualifies. The native outcomes decide the bracket and reward; no result or
title is forced.

Observed away–home scores: managed semifinal 4–5, sibling semifinal 5–15,
final 2–12. Yard Club won its semifinal and finished runner-up. It ended
with 180 Season Cash, and seed 1 won the final. Expected
`ACADEMY_D1_POSTSEASON_PASS`. The isolated run did not grant a Career title
or write an installed slot. It does not cover a CPU-only final or missed playoffs.
