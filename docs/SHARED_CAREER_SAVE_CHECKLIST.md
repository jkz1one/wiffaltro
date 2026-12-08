# Shared career save: implementation and release checklist

Use one checkpoint lifecycle across the installed game. Different league rules
may supply typed state and validation, but must not introduce a separate authority
for progress. This is not a new save format or a migration of existing slots.

## What today's source actually routes

| Career route | Authenticated local Continue coverage |
| --- | --- |
| Standard D2 | Banked championship head only. Other heads use strict Continue. |
| Standard D3 | Initial-offer heads in the explicitly supported range. Retry and later dialects are not covered by this adapter. |
| Standard D4 | Banked champion candidate only. The no-save shape test passed; an earned native fast Continue and exact Scramble proof still need qualification. Other D4 heads keep strict Continue. |
| Standard Scramble | Installed drafts earned from Standard D2 and D4. See its snapshot guard for support by state. |
| Equipment D2 | Eligible regular-season journals; not retry, playoff/close, or other omitted head shapes. |
| Equipment D3 | Opening-hold and retry dialects accepted by the Equipment shape check; do not infer complete postseason or rollover coverage from regular-season tests. |
| Carried Dynasty | One compact carried shape and supported regular-season states. Earlier/later carries, playoffs, and close are not covered by this adapter. |
| Other installed routes | No coverage through these four adapters. Inventory their existing proof or strict-reader path before connecting them; no assumption that every planned mode is already installed. |
| macOS | Not qualified. The installed career gate and checkpoint identity depend on the Linux launcher and package layout. |

The existing authenticated storage binds the image to the exact canonical save,
archive, local profile and trusted package. Keep those checks and the original
strict reader. A missing, bad or stale image must never block a valid save, pay
out again, overwrite a backup, or become authoritative.

## Order of work

1. Use one menu-adoption path for eligible checkpoints. Test empty, busy, miss
   and hit without touching saves; re-run the real Continue paths before promotion.
2. Use the established post-save snapshot pattern for each lifecycle transition:
   draft, completed but unpaid game, settled round, purchase, playoff, banked
   championship and next season. Save the earned result first; refresh only from
   that exact committed revision. No reward or purchase on reopen. Cover carried
   Dynasty as well as regular careers and paired Doubleheader games.
3. Qualify strict import and damaged-image fallback on isolated copies. Preserve
   original/previous slots and immutable pages. Test the exact released package,
   stale revisions, interruption before optional image publication, and an older
   valid version. First verification is a separate reachability and timing gate.
4. Put native Mac writer ownership, exact bundle identity and safe fallback
   behind the same lifecycle. Linux timings do not qualify the Mac.
5. Record fresh-process Continue-to-control, result-to-save, settlement-to-menu,
   and first-import verification separately. For broad regression checks reuse
   earned fixtures and target the affected transition; reserve season playthroughs
   for integration and release gates.

The contract smoke test in `tools/qa/shared_resume_checkpoint/` is a no-save test
of menu adoption. In an isolated assembled engineering project, copy
`resume.gd.txt` and `resume.tscn.txt` to the project root as
`wiffaltro_resume_checkpoint_test.gd` and `wiffaltro_resume_checkpoint_test.tscn`.
Run Godot 4.6.3 headlessly with isolated user-data and the test scene as its
entry point. Do not include the QA scene in a distributable package. It does not
test league-specific replay, durable writes, timings or native Mac.

For Standard D4 the additional no-save fixture is `d4.gd.txt` and
`d4.tscn.txt`, copied as `wiffaltro_d4_checkpoint_test.gd` and
`wiffaltro_d4_checkpoint_test.tscn`. It checks malformed payload refusal
and a missing local image. The fixture does not establish that a real title
reopens or that the Scramble offer survives.
