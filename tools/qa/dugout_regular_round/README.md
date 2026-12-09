# Installed Dugout regular-round QA

This optional driver advances **one** already-earned regular round in the
installed Linux Career Forward Qualification build. It is not included in a
distributable build and is not a substitute for player input testing. It uses
the real Continue, Play, result, CPU and settlement controls. The engine's
match automation plays the actual managed fixture; the driver never submits
a made-up result, edits save bytes, advances standings directly or grants a
title. It supports the existing starter Dugout fixture with Emery Lane at
Fielding 4, not every lineup or mode.

1. Start from a reviewed Career Forward Qualification assembly. In a
   throwaway copy only, add this template to the bootstrap directory as
   `dugout_round_qa.gd`. Have the bootstrap add its node before opening
   the integrated scene, only when `W1107_MODE` is `round` or `cold`
   and the data root is a fresh isolated QA root. Do not add any QA hook
   to published runtime source. Use the stock launcher's ownership and
   packaged entry checks. Compare mounted pack entries against the reviewed
   QA baseline; no game assets or runtime code should differ.
2. Use the QA bundle preflight to stage both verified committed slots and
   all required pages in a fresh Linux profile. Do not use a player profile.
   Set `W1107_EXPECT` to JSON with exact wire SHA-256 values `head` and
   `previous`, completed `round` count, expected `cash` and
   `scores` in fixture order (away, home). The driver accepts only its
   specific Dugout Base scenario. Regular-round mode starts after at least
   two paid rounds and stops before trying the postseason.
3. With `W1107_MODE=round`, look for `ROUND_QA_PAID`. It reports the
   settled round and the new expected values separately from the timing
   of Continue, the managed result commit, and the three settlement actions.
   Open the same committed result in a separate process with
   `W1107_MODE=cold` and those exact new values. A cold check must report
   `ROUND_QA_COLD` without changing either slot.
4. Verify and retain the audited synthetic checkpoint before advancing
   again. An interrupted run may already have a managed or CPU result
   committed. Inspect that revision and use the appropriate pending-round
   path; do not retry the match, discard real results or pay a round twice.
   This template does not authorize shipping on Linux or macOS.
