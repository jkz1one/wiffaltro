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

## December 31: full Dynasty stadium editor

Mac UI run 52958620978 stopped at the reviewed source gate, before
rendering. An independent Godot scan of all 1,246 merged source pins on the
assembled forward project (with its original config) identified exactly
four changed presentation files; the other 1,242 were byte-identical.

| Resource | Previously reviewed SHA-256 | Reviewed successor SHA-256 |
| --- | --- | --- |
| shared_stadium_pool_ui.gd | 519674780f424f9deccf23c328c002fa7e223862996e2f3515411b8841a940c5 | 39392fb0f9e43eebb94e10ad9f21d12d6755621b0d758c682b9cadf5ce8df6aa |
| shared_stadium_workshop_ui.gd | db47d6d010b97d445d71799e0de985a5b9d8122b8ef10215ecefded3ad6d17e3 | 23bdf08d7fda56263d3cba4de45643ee8073a7100e2364f3cf82441a5526c64a |
| stadium_advanced_wall_ui.gd | 60409e727cace2d19aea9c79df8fb36e9c72e313a1982b8bf61aba89c89f77cf | 050963615cf9208f9ec70e120db03ffca2384d26624e09a720f2d8baa085acc0 |
| stadium_career_access.gd | df32a1db8706b9981b1afac37993ed6b57b843be322dc8216360ce33ec8f2cd8 | bc843155637101cd7a60bf13b77f1fe0ae24bec600ed6ffbee30863d5deb1f23 |

All four paths are under src/presentation/stadium. Review: the compact
Dynasty entry uses checked installed App context instead of a fictitious
live season. Native catalog, wall and pool panels preserve the native
proposal and validation functions, with one explicit Apply for the
selected future layout. Unbound context, purchases and Apply refuse;
the controlled detached purchased chair and advanced wall preview render
without an installed save. Compact captions use item names and numbered
copies, true milestone requirements, and plain language; legacy shared
discard wording remains unchanged (19 navigation checks passed).
Native visible full-editor captions are additionally checked by the
targeted Mac navigation probe.

Only these four literal pins and the forward inventory digest change:
27c83ad5f49a90ffb8c987f307c57f90e20a69b4051bfa400c6aec3a5df07954 ->
b90c426e3c658459dedc642198aacadb61fd3614c666a6af50893ca806775291.
The unchanged package source audit passed all 1,246 pins with the
new sorted digest independently recomputed. The baseline profile,
broad Pool Party pin, gameplay rules and source gate are unchanged.
This is an exact pin review, not a general refresh or a Mac package
pass; fresh native package and visual checks are required.
