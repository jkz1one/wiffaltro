# Career UI source-pin review (2026-12-24)

Mac Career preflight run 51683366863 passed the native lease, recovery and
universal bridge checks, then stopped at the reviewed raw-source gate. Its
previous successful run 51666924997 used commit
`325fa878103ad1242e3f61dbf9af40fe94b7a2c7`. Comparing the exact current
assembled resource bytes to the 1,246 reviewed forward pins identifies exactly
two changed files. The other 1,244 pins match (using the authored project
configuration rather than a scratch export configuration).

| Resource | Previously reviewed SHA-256 | Reviewed successor SHA-256 |
| --- | --- | --- |
| `src/presentation/season/season_shop_window.gd` | `39293a9ce0217e1fc04ef102f51aaa4ce7f385f9b3c1e48f637ff84ad12c151d` | `dd10625cbc2aecd07d550673f4618a962339c2c3bd23539fdf9da744de688eca` |
| `src/presentation/ui/clubhouse_theme.gd` | `19d1b5515525fcb9ffcd10b6883cfdb14971e45bcee9c01f3110313e6ed5671b` | `2c9e54bc9badac4b17c6cb603b7efdcf88ab0ea98ebbcfdcde6bcabf50b4d634` |

Review of the exact diff from that successful revision to
`1d23ee699495c0d0b6a24c3b7fc3fd3c8e1cd0e8`:

- Shop: Scramble presentation branches style wallet, sealed and fixed paid
  pack cards and the review receipt. The offer, quote, availability, recipient,
  purchase and skip commands remain the existing callbacks; grouping and
  responsive columns move controls without changing their bound commands.
  The non-Scramble branch preserves the original wallet and fixed-reveal
  behavior. Native installed Scramble read-only qualification at
  `7d4d6e4` verified current Cash, paid fixed choices, review/cancel and
  unchanged saved files; no rendered sign-off was claimed.
- Theme: primary gold buttons now have an ink focus border with no filled
  center, preserving existing foreground, action, sizing and the gold focus
  on dark secondary buttons. Native clubhouse qualification at `1aa07f5`
  verified Continue, directory disclosure and focus restoration. Visual
  contrast on a real display remains a separate acceptance check.

The explicit decision is to accept only these two reviewed presentation
bytes. The forward inventory digest changes from
`b0f3a00e0dcbbda91fe6ba503e6893a9d58fe6959d9fb204c60e3ff3785b3f69`
to `27c83ad5f49a90ffb8c987f307c57f90e20a69b4051bfa400c6aec3a5df07954`.
No stadium, replay, fixture, physics, gameplay catalog, broad source pin or
runtime verification rule is changed. This is not a blanket pin refresh; an
unreviewed changed or missing resource must still fail. Native Mac package
acceptance is separate and must be rerun for the new revision.
