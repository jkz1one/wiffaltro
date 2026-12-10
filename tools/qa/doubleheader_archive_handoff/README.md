# Archived Dugout D1 → Doubleheader native QA

Test the installed Linux career menu against an isolated, independently
verified historical test career. Never run this driver against a player
profile or include it in a distributable package.

The handoff input is the original banked Dugout D1 championship, with its
one exact Base archive page and no previous slot. The separate cold control
is the historical four-pick Doubleheader draft with both original title
pages. Obtain the fixtures from authorized private QA custody. No saves,
archive bytes, signing keys, or derived local checkpoints belong in Git.

Overlay the driver in a reviewed Forward qualification package, keeping
the production engine, worker, launcher, admission checks and project
resources exact. Only the isolated owner on Linux is qualified here. Supply
`W1122_MODE=handoff` or `cold` to the QA entry point and set
`W1122_EXPECT` to the expected primary and previous slot SHA-256 pair
(empty string means the previous slot must be absent). The native profile
must be disposable under `/tmp/wiffaltro-qa-data-*`.

- Handoff uses Continue from the banked 5–2 title and verifies that Dugout D2
  and Doubleheader are offered together. Cancel must not write a slot or
  create the second title page. Confirm and each pick must rotate the
  previous exact primary; credits stay 433, Season Cash starts at zero, and
  the chosen roster exposes Pair 1, Game 1.
- Cold uses a separate process to exercise Continue without saving. It checks
  four picks, both exact pages, balances, both slot pins and the first
  playable pair action. Run it on the newly created draft and, when needed,
  on the unmodified historical four-pick archive.
- Neither test plays or settles the pair. It does not qualify other
  difficulties, a fresh contemporary championship lineage, Dynasty or macOS.
