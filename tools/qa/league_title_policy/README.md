# League title policy matrix

This headless test exercises the authored title-to-league policy. It checks
all nine leagues crossed with all five title tiers, true and false title
values, no-title entry, the union of multiple titles, and unknown title keys.
Its entitlement dictionaries are unit-test inputs, not actual earned titles.
The test doesn't write a save or establish that any league menu, match,
promotion, difficulty effect or Mac release is playable.

For an isolated Godot 4.6.3 test, create a temporary project without user
data. Copy `src/gameplay/season/league_unlocks.gd` to its project root and
copy `driver.gd.txt` as `check.gd`. Use a minimal `project.godot` with
`config_version=5`, then run Godot with
`--headless --audio-driver Dummy --path <qa-project> --script res://check.gd`.
Success prints `LEAGUE_TITLE_POLICY PASS vectors=94`.
