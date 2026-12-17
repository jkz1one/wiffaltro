# Doubleheader D1 title → D2 draft acceptance

One native headless test of the connected D2 handoff. Start from an independently
verified **generated, managed D1 title with its payout already banked**, not a
CPU championship, elimination, fabricated result, or real player profile. Prove
the D1 title in actual gameplay separately. The harness does not play a game.
It must not be included in a distributable package.

Use the repository's opt-in Doubleheader Linux builder. In a disposable copy
of its assembled project, replace only the bootstrap's final `_launch()`
function with `driver.gd.txt` and export the same profile. Keep the original
worker dispatch and native lock. For headless QA only, the native launcher's
foreground argument list may add `--headless --fixed-fps 60`.

- Set private, isolated HOME/XDG paths under `/tmp/wiffaltro-d2-qa-*` and
  `WIFFALTRO_D2_QA_EXPECTED` to the independent SHA-256 pair for the two
  wrapped slots (an absent slot is the empty string).
- `WIFFALTRO_D2_QA_MODE=smoke`: empty profile; prove the actual owned menu
  opens without offering a nonexistent career or D2.
- `WIFFALTRO_D2_QA_MODE=birth`: the actual Continue, D2 confirmation and one
  legal pick run in one process. Both slot rotations, four exact immutable
  pages and the unchanged bank are checked.
- Quit and launch a fresh process with `WIFFALTRO_D2_QA_MODE=cold`. Use the
  `slots` from the local `D2_QA_COLD_INPUT` line as the expected pair; pass
  the line's JSON object as `WIFFALTRO_D2_QA_RECORD`. Check same pick, next
  offers, bank, history and byte-identical slots.
- The read markers separate click, worker start/completion and menu readiness;
  the production worker timeout is not a performance result. No raw output,
  save, checkpoint, keys, or build cache goes into Git. A missing authentic
  input leaves the positive test unverified. This test does not certify D2
  field entry or rendered/macOS behavior.

[Godot 4.6 headless commands](https://docs.godotengine.org/en/4.6/tutorials/editor/command_line_tutorial.html)
and [DORA's test guidance](https://dora.dev/capabilities/test-automation/) favor
quick checks plus a small number of real acceptance journeys. Here the costly
journey follows actual menu controls; it does not stand in for routine checks.
