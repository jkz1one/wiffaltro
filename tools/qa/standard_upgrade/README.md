# Standard Base: older gameplay version refusal

With the normal Linux Forward qualification profile, use the verified generated
Standard Base fixture CP1080 (one settled round and 6 Cash). Preflight its ZIP,
both slot hashes, and archive requirements with `verify_successor_qa_bundle.py`;
get exact pins from the independent custody record, not from the ZIP itself.
Do not use a player's profile. No fixture bytes are included here.

In a disposable copy of the assembled project, replace only bootstrap
`_launch()` with this driver. Export with the same features and pinned
authored project. Keep the native owner/worker routing; only the QA foreground
launcher adds `--headless --fixed-fps 60`. Set private HOME and XDG paths
under `/tmp/wiffaltro-standard-compat.*`, and supply exact before-run slot
hashes as a two-element JSON array in `WIFFALTRO_QA_EXPECTED_SLOTS`.

Set `WIFFALTRO_QA_EXPECT` to:

- `old`: original `eb765c7` build. Continue must show all three exact scores
  and 6 Cash, with both slots unchanged.
- `new`: current build, same untouched fixture. Input is structurally
  recognized but the gameplay fingerprint differs. Continue must show the
  specific mismatch notice, not admit a season, and leave both slots intact.
- `damaged`: separate disposable copy on the current build. Change one
  body byte without renewing the outer checksum and record that test copy's
  inputs. The generic unverified-file notice must remain, with no write.

No gameplay, migration, checkpoint reuse, or player-facing build is qualified
by this check.
