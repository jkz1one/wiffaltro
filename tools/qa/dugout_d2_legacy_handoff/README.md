# Ordinary Dugout D2 handoff under archived gameplay rules

This fixture is the generated CP467 ordinary Dugout D1 champion, not a
Doubleheader champion or a player profile. Under the normal current gameplay
fingerprint, Continue refused without writing. The same historical rule
resource used in [the Standard legacy probe](../standard_upgrade/LEGACY_CONTEXT_QA.md)
can isolate the exact older gameplay fingerprint here. Do not use the legacy
resource for stock builds or change a saved fingerprint.

1. In a disposable Linux QA export of recovery `5f98846e9ed40df08cd834814dadda9ed0729149`,
   use the exact historical `physical_context.gd` described in the linked
   probe, retaining the fixed native owner and worker dispatch. Verify the
   archived gameplay catalog measured by the launched runtime. Use the
   driver as bootstrap launch code only. No stock game file or export
   preset should incorporate it.
2. Isolate verified generated CP467 bytes at a fresh private data root with
   prefix `/tmp/wiffaltro-cp467-d2.`. Stage the exact champion primary and
   the sole exact Base page; there is initially no backup or D1 page.
   Compare against the independent custody record. The driver does not
   create or import test inputs.
3. With `WIFFALTRO_CP467_MODE=handoff`, the checked native actions are
   Continue, Start Dugout D2 Draft, Cancel and then Confirm. Cancel is
   read-only. Confirm must produce a D2 draft with no picks, 433 Club
   Credits and 0 Season Cash. The exact champion becomes the backup. The
   ordinary D1 archive page must retain the full 33-score history and
   championship receipt; it is not the different page used by the
   Doubleheader handoff. Audit both slots and both ordered pages and verify
   the synthetic backup before cold testing.
4. In a new native process set `WIFFALTRO_CP467_MODE=cold` and
   `WIFFALTRO_CP467_D2_PIN` to the exact independently checked new primary
   SHA-256. Continue must recover the same draft, title, credits and
   both pages without writing.

## Observed on Linux

First strict historical title Continue took 181.465 seconds. The original
confirmation harness incorrectly expected the Doubleheader page hash and
exited after the game wrote the draft. Independent envelope, exact parent,
receipt, all 33 scores, credits and ordered-page checks proved the actual
write, and the exact synthetic checkpoint was backed up. With the ordinary
D1 page assertion corrected, a new process cold-opened that exact saved draft
in 175.297 seconds without writes. Pack comparison confirmed only the test
bootstrap changed between the two exports.

These are strict first verification times, not everyday load times. This
does not establish current-catalog migration, a played D2 match, a live
player-facing build, Mac behavior or a complete beta. No saved data is
included here.
