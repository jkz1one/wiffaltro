# Dugout Career continuation QA

A Linux test overlay for the installed Career qualification build. It exercises
the existing menu, normal gameplay, CPU games, and native settlement on
disposable, generated test saves. It contains no save or runtime data and is
not included in a distributable game.

## Setup

Build the pinned Linux Career qualification package with
`tools/build_successor_engineering_linux.py`. Work in a disposable copy of
its assembled project. Preserve the Career bootstrap and its worker entry
points before `func _launch()`, then append `driver.gd.txt` in place of that
launch body. Export the same Linux Engineering pack with the pinned authored
project. Run it with the normal compiled Linux Career launcher; in this
separate QA build only, add `--headless --fixed-fps 60` to the game argv. Do
not change launcher admission, locks, worker handling or gameplay timing.

Set HOME and XDG directories to isolated test paths. The data path must be
beneath a new `/tmp/wiffaltro-fresh-campaign.*` directory and have the normal
Career qualification profile leaf. Start from a verified, generated primary
and backup, not an original or shared player profile.

## Modes

- `WIFFALTRO_QA_CAMPAIGN_MODE=next`: reopen a paid round through Continue,
  verify the existing training result, play the next actual managed fixture,
  and save the score unpaid through the game UI.
- `WIFFALTRO_QA_CAMPAIGN_MODE=settle`: reopen the held fixture and run any
  pending CPU games, then check that the normal payout happens only once.

Supply `WIFFALTRO_QA_CAMPAIGN_RECORD` as JSON. A paid record has `round`,
`scores`, `cash`, `next_fixture`, `picks`, and `pins` (primary and backup
SHA-256 in order). A held record has the exact `score` and `pins`. In settle
mode, supply the previous paid record as `WIFFALTRO_QA_CAMPAIGN_PRIOR`.
The training record in `WIFFALTRO_QA_CAMPAIGN_TRAINING` contains `target`,
`stat`, and `after`, from an actual purchase in this test campaign. Set
`WIFFALTRO_QA_SNAPSHOT` to a separate new directory under the isolation root.
The driver stops at an unexpected state instead of inventing a fixture or a
reward. Take only audited synthetic slot pairs to a verified private backup.

## Timing and integrity

The test observer waits for the app and CPU runner to become idle before
checking file digests. Hashing the entire primary and backup on each active
simulation frame can dominate the measured runtime. Both input and output
pins and the exact commit and payout assertions are still checked. This is a
test-driver fix, not a gameplay, save validator, or macOS performance change.

`NEXT_NATIVE_CONTINUE`, `FRESH_CAMPAIGN_ON_FIELD`, and
`FRESH_CAMPAIGN_ROUND_STEP` report separate measurements. Godot's engine
monitor samples are rolling-window maxima, not totals or average frame
latencies. Do not use these headless Linux numbers as a Mac release claim.

## Season boundary drivers

Use the same isolated bootstrap setup. `postseason.gd.txt` handles the
end of the regular season and normal Season Close confirmation
(`WIFFALTRO_QA_CAMPAIGN_MODE=close`). The actual Dugout Base Linux campaign
verified the missed-playoff branch: ten managed games, all corresponding CPU
games, a complete CPU bracket, one terminal payout, and one native Season
Close. The managed semifinal/final test branches are scaffolding, not proof
that those paths have passed.

`next_season.gd.txt` first opens the closed save and runs the normal
`PREPARE NEXT SEASON` (`WIFFALTRO_QA_CAMPAIGN_MODE=prepare`). Its result
retains all old scores, the close receipt and the persisted proposal seed.
Preserve and independently verify that synthetic slot pair before opening it
for `WIFFALTRO_QA_CAMPAIGN_MODE=start`. The second process uses the ordinary
confirmation to open an empty same-tier draft. The tested Dugout Base
campaign carried the exact bank, started with zero Season Cash, and did not
grant a title or D1. This is not a claim that an in-game old score archive
is exposed by the new draft.

## Archived Dugout retry

The native installed Dugout Base retry pins the exact verified closed owner
before replacing the active season. Keep the compressed, immutable
predecessor page with the slot pair. A missing or altered required page
must not admit or rewrite the new save. This retains the preceding
season's native record; it does not change the title requirement or enable
a later-season Dugout D1 entry.

Use `retry_archive.gd.txt` with the same isolated Linux export setup.
Its `start` mode starts from a verified prepared proposal and checks the
actual confirmation, exact bank balance, and byte-for-byte predecessor.
Its `cold` mode checks normal Continue with the exact page; its `missing`
mode exercises refusal on a disposable copy with the required page absent
or damaged. Never alter an approved source fixture or original player save.
