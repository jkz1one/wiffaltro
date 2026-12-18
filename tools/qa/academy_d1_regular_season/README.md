# Academy D1 regular season and bracket (Linux QA)

Use the exact candidate files in the Linux Forward QA export with the
provided driver as its launch body. Retain the fixed worker dispatch.
Supply the verified synthetic `academy-d1-two-rounds-qa.json` in a private
data root named `wiffaltro-academy-d1-regular-season.*`. Do not use a player
profile. Run headless at fixed 60 fps.

The driver strictly reconstructs the exact two saved test rounds instead of
replaying them. It physically plays only the remaining managed and CPU
fixtures. It stores the actual managed result and each CPU report before
advancing the date, so a later test can reuse exact prefixes. Early payout
and reversed CPU order are rejected at each date.

Observed: ten paid dates, 30 games, 150 Season Cash, and native playoff
seeds [1,0,3,4]. Yard Club qualified second. Game 10 took the club to the
seeded semifinal boundary without playing either semifinal or awarding
a championship. Expect `ACADEMY_D1_REGULAR_SEASON_PASS`. This is a real
simulated season on a synthetic draft, not an installed Career slot,
an earned Academy Base title, or a completed postseason.
