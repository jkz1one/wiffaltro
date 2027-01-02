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

## January 1: direct movement of an already-owned obstacle

The actual shared Workshop picker offered an owned cone or lawn chair at a
new location, but kept the original placement and generated a duplicate.
The full layout validator correctly refused it without moving the item.
The fix is limited to the existing preview transformation: remove any old
spot for the selected copy, preserve its existing quarter-turn rotation,
store a displaced destination copy, then call the unchanged guarded full
validator. Same copy ownership, no debit, no save or physical rule change.
The before/after isolated real callback regression is 12 failures of 41
versus 41/41 passing, including starter/v3 fields, storage, stale callback
refusal and exact original paid ledger.

| Exact reviewed resource | Previous SHA-256 | Corrected SHA-256 |
| --- | --- | --- |
| shared_stadium_workshop_ui.gd | 23bdf08d7fda56263d3cba4de45643ee8073a7100e2364f3cf82441a5526c64a | 0e00569edbae846bf4b23ee631237a093a727b3e7897fbc4c283acba54827987 |

An independent inventory reconstruction proved that reverting this one
hash restores the prior exact 1,246-source Forward map. Corrected map:
b90c426e3c658459dedc642198aacadb61fd3614c666a6af50893ca806775291 ->
e448db55355c84c6f227bf562a42124647f4081a12db63aa2c3cef22ad3437eb.
The stock package raw-source audit passed all 1,246 pins; no base profile
or verifier rule was relaxed.

The isolated opt-in night candidate's previous exact review and rendered
profile were independently reconstructed. Only this same UI dependency
changed; all other 1,250 pins and the existing fixture/renderer identity
remain unchanged. New opt-in map
7bb871235f69cf041794b28d3911022e72c8afcf216189c7b96b56c9206a20a1,
candidate dc20ee36a7e81c56e3f86178c28b21bbf9eb1b4a89dd3e26966cf9e3ef044fca,
review 01ae812b7eeeb91e2525d44f00c0bb37570902a6dcd0808cee3249191ed79e93,
rendered profile 5cef5238777e58957d667b1096a33f8949e6d1a7cb75e0f48bb77ed9837cd8f0.
The separately pinned opt-in overlay had two stale stock source hashes from
the later Equipment/wording work. The exact prior three added/removed night
call lines were re-reviewed and rebased onto the current audited App/Store;
the remaining six overlay patches are unchanged. The new eight-file overlay
and exact 1,251-source enrollment passed locally; no default game behavior,
prior package or existing save is changed. Native package checks are separate.
The Godot raw-source package audit also passed the fresh opt-in assembly
with the exact resulting 1,251-source map, including the rebased App/Store.
The stock raw-source audit passed with 1,246. Neither source proof is the
actual native rendered or owner-installed field acceptance.

## January 1: Grand III cold geometry comparison

The controlled Standard D4 final mounted, then the whole-game test timed out.
A separate native bounded profile showed 106.245 s in nine construction
comparisons of a 130.639 s mount, and 19.377 s in issued callback checks over
240 fixed-fps frames (lighting and context dominate the callback cost).
The cold Grand III lighting-root comparison was using the older reflection
path, unlike the existing retained geometry comparator. It now passes a
fresh local property-name scratch to both geometry traversals. The already
reviewed native engine, material selectors and ordered name schema still
required for reuse; unsupported objects fall back to reflection. Actual
property values, full byte equality, membership count, exact lighting-root
lease, receiver policies, snapshot and all authority checks stay unchanged.

| Exact resource | Previous SHA-256 | Corrected SHA-256 |
| --- | --- | --- |
| stadium_grand_iii_public_construction.gd | 42194e237db6c501acb8305e84ff7a0aa57050971fbb99024e3e7ae380c95b5e | 4050377a8267c8e72822bd6661b51773274828690794c02d4aa4920a7aea4543 |

Independent native geometry probe: two freshly authored constructions each
produced 52,996,204 identical bytes under reflection and scratch.
Two-tree comparison fell from 17,699 ms to 4,057 ms; altered transform was
detected identically. No change to physical model or source-admission rule.
The previous exact 1,246-pin map was independently reconstructed by reverting
only the single changed pin. New map:
62db321f7552849379441997695258014c7bddaff8d36340e13d1896a7a1c99f.
The separately reviewed 1,251-pin compact opt-in map likewise recovered the
exact old candidate, read the same fixture and dependency inventories, and
passes enrollment with only this one new replacement:
40da9cc5a15dbf387f70f1d3d8d5d281eda1bc3fde9563c1775bfeb67c6ae561.
This is a deliberate single-file source review, not a blanket refresh.
The full native mounted comparison and hot callback costs are distinct.

The matched controlled physical timing probe then passed with the new source
in the exact authored Forward Linux project, all 1,246 pins rechecked.
After job preparation, mount was 68.433 s versus 130.639 s (47.6% less).
The same nine construction comparisons took 42.623 s versus 106.245 s.
Both 240-frame probes produced four pitch releases and reached the second
plate appearance with no interruption; after-mount timing was 22.349 s
versus 21.464 s, so this change does not establish a hot-path improvement.
No full match, payout, installed Career or platform timing is claimed.

## January 1: unseen Grand III CPU presentation refresh

Physical frame attribution showed duplicate receiver/actor presentation
refreshes dominate the unseen CPU final. The existing worker already
restores and freezes its cutaway. Only the exact issued, headless,
nonpresented, neutral Standard D4 nonplayer Grand III final now avoids those
visual refreshes, keeping the same bound display state. Presented,
force-visible, unfrozen, nonmatching or not-yet-issued paths are unchanged.
The physical per-frame, pitch, fielder, collision, native installation,
source, save and report checks remain unchanged.

| Exact resource | Previous SHA-256 | Corrected SHA-256 |
| --- | --- | --- |
| stadium_npc_public_property.gd | 1ebcb87175487184fae44d7e79cda415511f9c6176ee71e800429c112bd11cb1 | be081071afe1a036d2be0de2c5ded54c3363bbe873e1255e2b86e4896455d07f |

Native controlled 240-frame comparison: 22.349 s before, 9.185 s after;
same PA2, four releases and no interruption. Callback count 1,467 → 481;
all 239 property physics callbacks remained, as did the pitch, fielder and
ball-contact checks. The actual mounted full probe also passed the headless
scope, force-visible/presented/unfrozen refusal and physical guard control,
and progressed through the exact same early pitch/PA sequence. Full game
report not yet obtained. Baseline full simulation took more than 540 s
after mount while still in inning 3, exceeding the current parent deadline.
The sample does not establish installed player or Mac performance.

Reconstruction of both previous reviewed source maps by reversing only
this exact property pin passed. Stock map 1,246:
75b62f6ccd0ffda4c694560d081bf41652a5d2d8631e4cb58a774e6814a8ebd1.
Opt-in map 1,251:
a3aac8c57a301d05604d9a39e3b5d1d1aa5c40a432c3ce68bfddce4712dee57b.
The opt-in candidate's fixture/dependency inventory and exact previous
review were independently recovered; fresh isolated enrollment passed.
The native package workflow literal checks are aligned to these exact maps.
No other source pins changed.
