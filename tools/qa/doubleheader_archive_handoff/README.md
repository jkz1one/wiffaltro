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
`W1122_MODE=handoff` or `cold` to the QA entry point for the draft checks and set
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
- `play_first` starts from the exact four-pick draft pins, launches Pair 1,
  Game 1, and checks the on-field lineup. It uses the existing match
  controller through the actual end-screen Save and verifies the recorded
  score, original runtime binding, two title pages, and no change to paid
  history or balances. `held_first` reopens those exact committed slots in
  a fresh process and checks that only the unpaid managed result is present
  and the next CPU game is available.
- This QA does not qualify higher difficulties, a fresh championship
  lineage, Dynasty or macOS.

For the verified 3–7 held opener, `pay_first` uses both native CPU controls,
then settles Game 1 and verifies that a duplicate settlement writes
nothing. The exact paired journal, all three scores, the one payment, and
the next Game 2 control must survive `paid_first` in a fresh process.
Neither mode plays or settles the return leg.

`return_live` uses the verified paid 3–7 opener. It opens the actual return
game and compares all eight live players' starting stamina to the exact paid
workload from Game 1, after home/away reverse. It asserts the new pitch count
is zero, then exits without a write. `archive_paid` independently reopens
the historical complete two-leg pair with its exact six scores, shop journal,
titles and balances. It does not settle another game.

On the same currently verified paid opener, `play_return` checks carried
workload at native startup, then plays the actual return game through its
end-screen Save. The Game 1 journal, three paid scores and balances stay
unchanged; only the real held Game 2 result is appended to the pending
state. `held_return` cold-opens those exact slots, leaving Game 2 unpaid
with its first CPU game next. Neither mode pays Game 2.

For the held 2–12 Yard Club loss from the active test career, `pay_return`
uses both native CPU controls, adopts their exact reports, pays Game 2
through the native settlement action and checks that repeating settlement
writes neither slot. `paid_return` reopens the same paid pair from a fresh
profile. Verify all six actual scores, both title pages, 24 Season Cash,
433 Club Credits and the next playable pair; this is not playoff or
higher-tier coverage.
