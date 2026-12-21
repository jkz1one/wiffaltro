# Shared career save: implementation and release checklist

Use one checkpoint lifecycle across the installed game. Different league rules
may supply typed state and validation, but must not introduce a separate authority
for progress. This is not a new save format or a migration of existing slots.

## Current installed Linux coverage

A shared Continue entry is not the same as shared storage on every route.
The table distinguishes source eligibility from an actual restart tested on
an isolated earned save. An unlisted shape uses its existing reader, not a
new checkpoint adapter.

| Career route | Current source route | Release evidence and gaps |
| --- | --- | --- |
| Standard Base, first ordinary season | Common career reader; explicit handling for interrupted staging beside a healthy primary. | Native draft, managed result saved unpaid, CPU results, one-time payout, Shop, earned development upgrade and next fixture verified. Pregame batting order and defensive roles use the same bound writer on first installed Standard Base; existing contracts and paid results stay intact. A stale recovery action left a newer valid primary and backup untouched. Fresh recovery preserved the upgrade. Missing or damaged primary is not recovered from an older backup. |
| Dugout Base, first installed season | Common career reader and bound pregame writer for the first native Dugout draft. | Installed Linux draft, batting order and defensive roles, managed Opening Day, two CPU results and one-time round awards verified. An earned development card was bought and applied once, cold Continue preserved the results and upgraded fielder, and the upgrade appeared in the next live fixture. Later tiers, playoffs and Season Close are not qualified by this case. |
| Dugout Base, installed retry history | Keep the exact closed season when starting another Base season. An internal ordered-page proof can verify an earlier season that missed playoffs without granting a title. | Closed season with 33 scores and 41 Club Credits, including the five earned CPU reports at the final regular-round boundary, rederived the exact empty Season 2 draft from isolated Linux evidence. Altered page rejected. The replay is an ancestry check, not Continue timing or an earned later-season D1 unlock. |
| Dugout Base, repeat-season proposal | Prepare the exact next Base draft from the banked close of a previously archived Dugout season. The normal confirmation path still owns the separate immutable-history write. | An actual installed Linux QA Season 2 semifinal exit reopened with 33 scores and 115 Club Credits. Prepare Next Season produced a proposal-only write and preserved the prior close as the exact backup. No title, new draft, or confirmation is implied by this check. |
| Dugout D1, later-title source staging | Read only the bound installed retry and its exact retained native predecessors. Rebuild the ordered replay inputs; only an independently replayed championship can produce a draft candidate. No menu or write route is added. | A real active Season 2 save rebuilt the byte-identical Season 1 page even when the old close retained its confirmed next-season proposal. Altered proposal seed, wrong lineage and stale current revision were rejected. Active career did not open D1; neither slot changed. A later-season championship and D1 launch remain unverified. |
| Dugout D1, later-ordinal read/close support | Bind D1 provenance to the absolute career season and the full ordered page head. Keep the legacy one-page pin and the existing higher-tier rules. Still no public later-title writer. | Isolated Linux negative checks: the real missed-playoff close and a repeated archive page cannot create a D1 draft or award. The active native retry retained its exact scores, currency and slot hashes. Genuine later-season D1 birth, read and close are not yet verified. |
| Dugout D1, retry-title background verification | The fixed read-only worker selects the exact closed slot revision, replays the prior seasons and latest championship, and returns only a candidate fingerprint. No player route or write authorization is attached. | Isolated Linux checks rejected the active non-title retry before spawning a worker. Protocol tests rejected a stale nonce, failed process and trailing data. Save slots were unchanged. Genuine championship worker success and parent commit remain unverified. |
| Dugout D1, later-title menu entry | The normal installed menu can request a later earned title check. The parent compares a locally rebuilt candidate with the fixed reader’s exact proof, keeps all immutable pages, then publishes the exact current revision through the existing writer. Equipment retains its original first-season eligibility. | Isolated Linux checks refused active-season D1 and Equipment entry, unverified/stale parent commits and wrong archive history without slot writes. Actual later championship, positive draft birth/reopen and subsequent difficulty unlocks remain unverified. |
| Dugout D2/D3, later-season continuation | Preserve the absolute career season through ordered reads and close folds while deriving title requirements from difficulty. Older D2/D3 start shapes remain valid; D4 keeps its previous boundary. | Isolated Linux checked original and later ordinal wire shapes, rejected wrong tier/close/duplicate pages, and refused a real non-championship archive without writing. Actual later D2/D3 gameplay and title handoffs still require a genuinely earned predecessor. |
| Dugout D4, later-season ancestry and loss retry | Use the actual career season for ordered D4 ancestry, qualified-loss close and the two existing retry slots. Keep the same bracket, reward rules and strictly authenticated close. | Linux wire checks distinguish a valid relative close from the wrong predecessor; duplicate ancestry and the genuine non-title save were refused without writes. Real later D4 admission, qualified loss, retries and managed finals are not qualified by this check. |
| Dugout Base, subsequent cold Continue | Linux may reuse a local authenticated proof for the exact immutable predecessor chain after a strict restore. The current snapshot and fold still validate; a missing or invalid local proof falls back to normal strict restore. | Same isolated Game 7 save, separate processes: 17.9 s first Continue, 8.8 s with its verified prior checkpoint; corrupted local proof triggered a 17.3 s strict restore. Damaged actual history page was refused with both slots unchanged. No title proof is bypassed; first-open performance and Mac are not covered by the speedup. |
| Standard D2 | Shared Continue for a valid banked championship head; other eligible D2 heads use their strict reader. | Verified banked title, fast reopen and safe fallback on a damaged optional image. Do not infer regular, unpaid or shop checkpoint coverage from this case. |
| Standard D3 | Shared Continue for validated initial-offer v1 and head versions 1–8. | Verified Round 1 and Round 2 result and payout states and an earned Shop purchase. Retry and later report-page dialects need separate qualification. |
| Standard D4 | Dedicated installed reader, including specific earned archive and Scramble handoff paths. | No shared banked-head adapter promoted. Keep the source-only candidate separate until an exact earned save, unlock handoff and fallback can be tested. |
| Scramble earned from Standard D2 or D4 | Shared menu adoption of the existing bound pregame or paid snapshot; strict reader on miss. | Paid cold reopen and damaged-snapshot fallback verified for a selected earned path. Qualify later/held states and each origin separately. This is not the Dugout-origin named Scramble route. |
| Equipment D2 | Shared storage for eligible regular journals and the exact first banked managed championship. | Selected regular and banked heads verified, including damage fallback. No extension to retries, repeat titles, unpaid postseason or interim playoff states. |
| Equipment D3 | Shared storage for eligible opening-held journals (including later regular or supported postseason shapes) and exact eligible retry drafts. | Banked championship reopened with the same 33 scores and receipt and recovered after optional image damage. That fallback had an intact previously verified origin; it was not a true first import. Check every other retry or postseason shape on its own. |
| Carried Dynasty | Shared storage for compact ordinal 4, one exact carried history link, the held and paid Opening Day boundaries, and supported regular-season states. | Linux Opening Day managed save, both CPU holds and payout reopen through the shared image. Held and paid Opening Day and selected Round 6 saves passed strict fallback after optional-image damage. An absent required Opening Day archive still refuses admission. Earlier/later carries, playoffs and Season Close are not qualified through this adapter. |
| Doubleheader | Shared storage covers the early eligible states, both legs of Pairs 3–5, and CPU-only postseason. Intermediate Pair 2 CPU states and player-qualified playoffs retain their existing reader. | Pair 5 tests covered Game 1 with both CPU scores, Game 1 paid, and Game 2 with both CPU scores (9.1–10.5s repeat Continue). CPU-only postseason tests covered the bracket offer, one semifinal, and the closed season (11.7–12.6s). Damage fallback and missing-history refusal were checked. Direct shared refresh after CPU playoff append or close was not tested. A focused first-import fix reduced CPU-playoff verification from 101.2s to 51.9s on one exact archived Linux case; first import still takes minutes. |
| Academy Base | The shared slot holds an exact-revision verification marker for eligible early active saves with both predecessors embedded in the canonical slot. The normal owner is restored and checked on every reopen. | Archived unpaid Round 2 and the paid round reopened in 2.2–2.8s on repeat (38.6–39.3s first verification). A damaged optional marker fell back to strict verification. Exact scores, both titles and both upgrades survived. Later rounds, postseason and higher tiers are not qualified. |
| Sponsorship D1 | Uses the exact-revision marker with strict fallback for eligible draft, regular-season, managed-playoff and selected closed states. | Installed Linux completed a 10–0 regular season, won the managed semifinal 14–4 and lost the managed neutral final to the Comets 16–22. Final payout applied once. Runner-up Season Close banked 114 Club Credits once; a fresh strict Continue reopened all 33 scores, 186 Season Cash and 888 Club Credits in 134.36 s with both slots and historical pages unchanged. D2 correctly stayed locked. In a clean Linux profile the same banked runner-up save took 138.94 s on strict first verification and 12.17 s in a fresh repeat process; missing an immutable history page still refused admission without changing either slot. A separate playoff save repeated Continue in 13.8 s after a 73 s first verification; missing required history still refused admission. The D1 title-to-D2 handoff was later verified in the distinct D2 campaign below; Mac is not qualified. |
| Sponsorship D2 | Existing installed Career draft, regular rounds, playoffs and Season Close. | Earned Linux QA campaign finished 7–3, won the managed semifinal 13–3 and final 9–6, and banked the championship and 233 Club Credits once. A fresh process restored all 33 results, 164 Season Cash and 1,350 Club Credits with both slots unchanged. See earned D3 below; Mac not qualified. |
| Sponsorship D3, earned season, playoffs and Close | The earned native route admits the draft, Shop, ten regular dates, managed playoffs and exact paid Season Close. Held and paid results use the native journal. Public start and D4 remain gated. | Installed Linux QA: 5–5, No. 3 seed, semifinal win 15–4 over the Lanterns, final loss 12–22 to the Rivets. Both managed games, the companion semifinal and one-time payouts were saved and verified. Season Close banked 116 Club Credits once (1,350 to 1,466). A fresh Continue retained the runner-up receipt, 33 scores, 156 Season Cash, four picks, prior titles, and both exact slots; a second Close was refused and D4 stayed locked. D3 sponsor effects, championship-to-D4 handoff, native Mac, and beta load speed remain open. |
| Sponsorship D4, earned draft custody | An exact paid and banked D3 championship can open the native D4 draft and save four picks in the installed QA route. The distinct D4 owner restores the original championship archive. Normal menu admission, Opening Day play, Shop and later dates are not enabled. | Linux targeted final began from the verified paid semifinal, won 41–1 and banked 239 Club Credits once. The D4 draft kept the banked title, 1,589 Club Credits, and four earned picks. A fresh Continue restored the same draft and its exact D3 championship ancestor without altering either slot. The real runner-up path remains blocked; gameplay and Mac are not verified. |
| Other routes (including Standard D1, higher Dugout tiers, Sponsorship Base, Earnings, Equipment Base/D1, and named Scramble) | Use their existing readers and progression gates. | No adoption by the listed shared adapters; this is not a claim that these modes or every difficulty have shipped. |
| macOS | Not qualified. | Linux writer ownership, local package identity and test timings are not Mac evidence. |

The authenticated checkpoint binds the exact canonical save, archive, local profile
and trusted package. Keep those checks and the original strict reader. A
missing, bad or stale optional image must not block an otherwise valid save,
issue another reward, overwrite a backup, or become authoritative.

A healthy primary plus interrupted staging is a different recovery case from a
missing or corrupt primary. An explicit recovery action must not automatically
promote an older backup. Where a shared adapter exists, optional checkpoint
damage is another distinct case: discard or rebuild the derived checkpoint,
not the committed save.

The installed Linux first-season Standard and Dugout readers also reject an
ownership Cash total that conflicts with its event journal. That validation
checks the managed build and the other five clubs before admission, without
writing either save slot. This is not qualification of other ownership stores
or approval to bypass their existing readers.

A fast exact restart and first import are separate results. The current
isolated pitch-check optimization returned the same proof rows and unlocks but
changed the catalog identity. Do not enable it in the existing reader or
relabel old evidence. See [the verified save upgrade policy](VERIFIED_SAVE_UPGRADE_POLICY.md).

## Order of work

1. Use one menu-adoption path for eligible checkpoints. Test empty, busy, miss
   and hit without touching saves; re-run the real Continue paths before promotion.
2. Use the established post-save snapshot pattern for each lifecycle transition:
   draft, completed but unpaid game, settled round, purchase, playoff, banked
   championship and next season. Save the earned result first; refresh only from
   that exact committed revision. No reward or purchase on reopen. Cover carried
   Dynasty as well as regular careers and paired Doubleheader games.
3. Qualify strict import and damaged-image fallback on isolated copies. Preserve
   original/previous slots and immutable pages. Test the exact released package,
   stale revisions, interruption before optional image publication, and an older
   valid version. First verification is a separate reachability and timing gate.
4. Put native Mac writer ownership, exact bundle identity and safe fallback
   behind the same lifecycle. Linux timings do not qualify the Mac.
5. Record fresh-process Continue-to-control, result-to-save, settlement-to-menu,
   and first-import verification separately. For broad regression checks reuse
   earned fixtures and target the affected transition; reserve season playthroughs
   for integration and release gates.

The contract smoke test in `tools/qa/shared_resume_checkpoint/` is a no-save test
of menu adoption. In an isolated assembled engineering project, copy
`resume.gd.txt` and `resume.tscn.txt` to the project root as
`wiffaltro_resume_checkpoint_test.gd` and `wiffaltro_resume_checkpoint_test.tscn`.
Run Godot 4.6.3 headlessly with isolated user-data and the test scene as its
entry point. Do not include the QA scene in a distributable package. It does not
test league-specific replay, durable writes, timings or native Mac.

### Sponsorship D1 championship Continue

A new exact Sponsorship D1 retry revision validates immutable history oldest
to newest. Each page is still required, and each native season, earliest
embedded archive and predecessor fold is still checked. Only one season's
predecessor proof carries into the next validation. Other routes keep their
existing restore paths. No save schema or title rules changed.

Installed Linux QA: the 15–6 championship save with 33 scores and 192
Season Cash previously stopped its background verifier and strict fallback.
With the sequential reader, first strict Continue reopened it in 125.827 s
with both slots byte-identical. A separate synthetic copy missing an older
required page was refused without changing either slot. This qualifies the
championship reopen, not a fast first load, title banking, D2 gameplay or Mac.

### Sponsorship D4 Opening Day

Installed Linux QA continued the exact D4 draft earned from the banked D3
championship. Opening Day accepted native batting and pitching controls;
the managed score was 13–3 (away–home). The managed
hold and its two scheduled CPU companions stayed unpaid until settlement.
Settlement restored all three exact scores, paid 16 Season Cash
once, and kept the roster and 1,589 Club Credits intact. A fresh installed
process reopened the paid save in 158.227 seconds and
left both slots unchanged. Repeating settlement did not change the balance.
This is qualification of Opening Day only, not a fast-load, Shop, later D4
fixtures, public D4 entry, Season Close, Dynasty, or macOS claim.

### Sponsorship D4 first Shop visit

Installed Linux QA opened the normal Shop from the exact paid Opening Day
save. The quote and cancellation left both slots untouched. Confirming
Cornerstone Concrete deducted 10 once from 16 Season Cash; the roster,
all three scores, the payout and 1,589 Club Credits stayed intact. A duplicate
submission was declined. A fresh Continue reopened the exact sponsor receipt
and balance in 192.562 seconds; opening the same Shop
showed it under active sponsors without a write. This qualifies purchase and
durability only, not gameplay effects, later dates, performance or Mac.

### Sponsorship D4 sponsored regular game

Installed Linux QA continued the exact Cornerstone Concrete purchase.
Round 2 accepted the normal Field setup and Anchor controls; the defensive
position stayed locked after a real pitch. The managed score was
19–20 (away–home). Both scheduled companions and
one native payout settled; all six scores and 22 Season Cash
reopened in 178.611 seconds with both slots unchanged.
This qualifies the sponsor's selectable field lock, this regular fixture,
and save/settlement. It does not qualify timed sponsor expiry, every later
fixture, the last regular game, postseason, Season Close or macOS.

### Sponsorship D4 postseason boundary checks

An isolated Linux QA case opened the previously validated paid Round 2
session and exercised direct score-only semifinal, final and award-table
cases in memory without replaying the entire schedule. The bracket used its
authored schedule and seeds. The three synthetic 33-score cases calculated
256 (champion), 129 (runner-up) and 93 (semifinal loss) Club Credits at the
fixture's specified records. No credits were written: score-only fixtures
were refused by the physical save/Season Close validators, and both real
input slots stayed unchanged. Installed D4 postseason gameplay, terminal
save/restore, actual Close payout, rollover, and Mac remain unqualified.
