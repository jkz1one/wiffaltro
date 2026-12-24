# Wiffaltro beta acceptance: current evidence and remaining gates

Updated 2026-12-24, recovery code `934a4e4`. Latest player-facing
source `6f71bb9`; the subsequent change adds Mac QA only. Main is not a release branch for
this work. This checklist is deliberately narrower than the chronological
development log. No title, save or new entitlement is embedded here.

**Evidence vocabulary.** Current native means an actual generated, disposable
Career in the reviewed current gameplay rules. Historical native means a
previous actual physical/installed test with its then-current checkpoint,
not a new-current-build replay; retain its evidence but do not silently
migrate the archive or count it as current. Controlled means no actual
player entitlement, even when a physical fixture or exact model reducer
is used. A recovery candidate is wired and checked, not necessarily
qualified for release.

## Player loops and league progression

| League | Evidence already obtained | Distinct remaining acceptance |
|---|---|---|
| Standard | Actual native Mac Base managed game, two CPU games, once-only +18 payout and cold reopen; earlier Standard native progression and five-tier model coverage. | Native Mac visual/Finder launch, and representative current higher-tier Career resume (not every date). |
| Dugout | Actual current Base championship after retry → D1 draft/paid opening; D1 regular loss and same-tier retry (all 99 earlier scores retained), ordinary Continue 0.98–2.6s on Linux. | Positive current D1 championship→D2 representative handoff and remaining relevant title gates, using an already earned compatible source. |
| Sponsorship | Actual Base→Academy entry; D2 title→D3, D3 title→D4 and earned alternative leagues; D4 opener, purchase, postseason loss and retry. | Final UI/polish and representative Mac player flow; don't re-run the same title, paid round or loss. |
| Academy | Actual current Base earned entry, played regular season/playoff losses, close/retry. D2–D4 isolated openings and D2 second round/lesson; direct upper title/receipt model. | Current genuine Academy title→higher-tier native handoff, upper-tier paid close and retry, and corresponding reopen. Existing current closed Base archives are losses, not titles. |
| Equipment | Actual current later-Dugout-title entry, paid Shop bat and use tally, 7–3 regular, semifinal win/final loss, same-tier rollover and exact 388 Credits/11 bat uses on reopen. Historical native title→Earnings and D1→D2→D3 (including real championship). | Current later-origin championship→Earnings/D1; current native D1 playoff-loss close/retry candidate, D3-title→Dynasty candidate, higher close. No another reroll of the two completed current finals. |
| Earnings | Historical actual earned Base handoff, Shop Hot Ball, second round and cold Continue (CP1222–1227); isolated D1–D4 paid openings and controlled D2 semifinal. | Current later-origin earned handoff, representative higher-tier playoff/close/promotion and reopen; isolated or score-only evidence is not an earned title. |
| Doubleheader | Actual current earned entry, both managed games and four CPU games settled, fatigue carried within pair, new pair workload reset, next pair first game and 5.3s cold Continue. Isolated D4 full pair; earlier historical Base completed close. | Current earned higher-tier close/title/retry and next draft; no replay of already paid pair or wrong-rules historical archive. |
| Scramble | Actual current earned entry, paid opener, pack purchase/recipient training, upgraded stat on live next-game roster, 1.5s repeat Continue; isolated D2–D4 openings and historical actual Base title. | Current genuine later-tier championship promotion and close/retry; exact historical title is older gameplay rules, not a current save. |
| Dynasty | Genuine current Sponsorship D3 title→Dynasty, two seasons including first actual closed 33-result season, 6-roster carry and zero new Cash, funded chair/cone in real home field; second-season paid rounds, gear buy/sale/restart, 39 total scores retained. | Equipment-title origin candidate; genuine later compact-season Workshop/yard and normal subsequent carry; actual home field/night leg; Mac. Persistent-roster rules remain in scope. |

All nine leagues are implemented to varying levels. The direct terminal
matrix (`d5c3ef5`) passed **160 controlled ordinary league/tier/finish cases,
1,488 assertions, zero native games or saves**. This is the current shared
reward/title-recognition and corruption-boundary test; no-repeat first bonus,
foreign-title refusal, altered receipt, unpaid record and wrong final all
passed. The separate pure title policy has 94 passing vectors. They do not
replace native close/transition evidence. Dynasty uses a separate owner
proof and its actual current two-season integration above.

## Candidate progression and Workshop connections

- Equipment D1 qualified loss close/retry: `e2e44a1` exposes both semifinal
  exit and runner-up only through exact journal cardinality and the existing
  bound physical fold, immutable page and once-only writer. Guard/missing
  source tests passed. Positive native candidate qualification remains open.
- Equipment D3 championship → Dynasty: `88d639e` exposes the existing exact
  origin route only from closed D3 and the same-league D3 championship;
  origin/invalid-source guard tests passed without modifying a generated
  development save. Positive current native birth/Continue remains open.
- Workshop daylight poles/flag/stored inventory: `2c78f82` exposes the
  existing later-closed paid writer and fixed site choices. Direct authored
  order, placement, storage, stale-quote refusal, spare and carried-layout
  checks passed. Installed funded purchase plus fresh reopen and admitted
  next home fixture remains open. Night-game ball visibility is a distinct
  acceptance check. Original daylight layout and first-season funded
  Workshop remain available.
- Shop equipped gear/sponsor handling stays in scope; actual own receipt
  purchase and sale are proven in the installed Shop. Outside-Shop equipped
  review/sale is an additional guarded UI route, not proof that Shop sale is
  missing; qualify it separately if exposed.

## Current UI and Mac qualification

Installed Linux control checks on existing genuine saved careers passed without
replaying already-paid matches or mutating saved progress:

- Scramble scorecard and paid training-pack Shop (`7d4d6e4`): held versus
  settled Cash, fixed paid choices, actual recipient review and Cancel.
- Clubhouse home and Doubleheader pair card (`1aa07f5`): Continue is the
  primary action, nine authored league requirements are optionally disclosed,
  and exact four-pitcher carried workload plus next action match the paid
  fixture evidence. Directory focus was restored on collapse.
- Season Close (`1d23ee6`): genuine Sponsorship D3 championship, all 33
  score rows, +239 banked award, 1,589 Club Credits, 162 Season Cash, and
  earned Doubleheader, Scramble and Dynasty choices. All ten archived
  payloads remained unchanged. The earlier controlled pending/abandoned
  cases forbid displaying an uncommitted award.

These are actual installed UI control and data checks, not rendered visual
approval. The Mac package's reviewed source gate initially refused two
changed UI resources. A narrow explicit review (`6f71bb9`) preserves the
other 1,244 pins, passes all 1,246 exact resource checks and still rejects a
deliberately changed staged Theme. The native stock Mac package run
51687169304 and distinct real Dugout paid-round/rendered-input run
51688136035 are queued as of this checkpoint. The latter is QA-only
(`934a4e4`) and does not alter the stock build. Rendered focus at both
target sizes, real visual review, native higher-league paid round/reopen,
private delivery of a verified distributable, and signing/notarization
(where required) remain separate gates.

## Release work order

1. Finish wiring known player-facing progression gaps and run a single
   representative direct or native test per distinct missing mechanic.
   Reuse exact compatible current earned archives. Preserve historical
   proof separately. Do not fabricate a title, alter the gameplay fingerprint,
   re-roll a completed game, or replay a complete season just to manufacture
   an unlock. If a genuinely unavailable positive fixture remains, record
   the specific native acceptance gap; a controlled test must not be labeled
   as a pass of that installed path.
2. Researched UI pass in `BETA_UI_FIRST_SLICE.md` and
   `BETA_UI_CAREER_HUB.md`. Result → settlement → Shop first, then Career hub,
   clear pair/season status and consistent focus at normal and compact
   sizes. Preserve callbacks, authored art, gameplay and input.
3. Export and qualify native Mac distribution, Finder launch, actual
   visual play, save/reopen and typical performance. Standard native Mac
   paid/reopen proof is real; higher-league infrastructure interruption is
   not a game failure or an implicit Mac pass. Do not ship before a
   distributable build is independently verified.

Do not tune player profiles or remove planned leagues, tiers, sponsors,
equipment, progression, Dynasty or Workshop to meet a date. Character design
and full tuning follow the first player playthrough. Keep original saves
unmodified, back audited source and generated evidence privately, and
verify each checkpoint before advancing.
