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

## Optional Linux compatibility handoff

This lane opens a separate copy with the pinned older rules; it does not
migrate a save, make the current game accept it, or enable Mac compatibility.
The Linux Forward package must explicitly enable both
`wiffaltro_standard_legacy_copy_v1` and `wiffaltro_standard_legacy_open_v1`,
compile its native launcher with the protected staging and opening features,
and install the pinned older companion under `save-compat/standard-base-v1`.
Stock builds do not expose the action.

With the exact synthetic input above, install the copy-menu QA driver
instead of the refusal-only driver. Run it first without the companion
(`WIFFALTRO_QA_STANDARD_MENU_OPEN=missing`) and then with the pinned older QA
companion (`WIFFALTRO_QA_STANDARD_MENU_OPEN=ready`, `WIFFALTRO_QA_EXPECT=old`).
Use separate, private test profiles under `/tmp/wiffaltro-standard-compat.*`.
The second test requires both the current menu success marker and the older
executable's independent slot-validation marker. Check hashes again after
both processes exit. The child PID alone is not evidence that a save opened.

The menu prompts before copying. Once the native readiness check passes, the
player can explicitly launch the older game. The current game retains the
original profile lock; the older game uses only the copy's own profile.
Future progress made in the older game stays in that copy.
