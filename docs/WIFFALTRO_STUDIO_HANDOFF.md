# Wiffaltro Studio: developer handoff foundation

## Product goal

The owner should be able to finish, tune, test, and expand Wiffaltro without
depending on direct source edits from an assistant for routine creative work.
Godot remains the runtime, renderer, scene system, and export machinery. Studio
is a game-specific authoring environment on that established engine, not a
second simulation or a replacement rendering engine. The private December 30
Mac playtest remains a separate, immutable candidate. A working development
beta, a decent cohesive UI, safe creator tools and a repeatable export come
before premium cinematic/audio polish, detailed character art, or final balance.

### First creator session

The standalone Studio build was delivered privately on December 30. Unzip
it and open it separately from the game. No Godot editor or code is required
for the supported draft controls. Keep existing game and Studio apps; the
two game versions share Career storage, but Studio has its own draft
namespace. If an existing Career is refused, stop without overwriting it.

1. **Roster:** find a player, adjust their four ratings, name, handedness,
   pitch repertoire/order, capacity or mastery. Test on the field, return,
   then save a revision. Undo or reopen a saved revision if needed.
2. **Pitch Lab:** choose an existing legal pitch and vary its authored flight
   parameters. Compare the original and draft trajectories, then practice
   with the selected player. Save the pitch draft separately.
3. **Economy / Leagues:** choose a real Gear/Sponsor price or league/difficulty
   reward proposal and compare the current rule with the proposed result.
   These are detached cost and payout scenarios, not actual Career earnings.
4. **Venue Lab:** place the starting cone, chair and receiver with the
   real site/capacity rules. Browse the 112 construction-register entries
   and compare their authored requirements and detached purchase quotes.
   This is not yet an editor for every expanded stadium asset.
5. **Workspace:** choose the saved components, inspect one before/after
   change list, open the combined field preview and save a portable JSON
   revision. Use the saved revision folder/import controls to retain and
   share a proposal. Existing workspace v1 files still reopen unchanged.

The current product edits drafts, not the installed game. For a first
reviewed-build path, use Workspace's source-review control for exactly one
changed roster rating, then hand the exported review to the developer/build
operator. A separately named exhibition app can be built from the reviewed
source, without importing Career or the Studio profile; close it and reopen
the unchanged earlier app to return to the old authored content. This is
a developer-mediated preview, not an owner-operated build trigger or
production Publish button. Keep playing the separate game candidate for
Career/Dynasty progression; a Studio preview never uses that save.

### Invariants

- The published game and Studio are separate entry points and save namespaces.
  Studio does not install, load, patch, migrate, or write existing Career saves.
- Use the real game definitions, physics, progression and validation. Do not
  invent another version of the game, or make edits to one table silently
  override another.
- Preserve a stable authored ID and explicit source revision. Draft changes
  are versioned and reversible; stale or invalid drafts are refused rather than
  silently applied. A preview never grants earned access, wallet rewards, or a
  real career result. Draft data is not a proof of save compatibility.
- Publishing is deliberate: inspect a content diff, validate references and
  rules, generate a reviewed source change, run tests, checkpoint remote
  source, build a separate playtest, and retain the previous release. Historical
  save readers and content signatures remain authoritative for their version.
- A tool must be usable without touching code. Avoid a sprawling generic
  engine editor: start with a complete workflow for one domain; expand the
  same document/preview/validation conventions to other domains.

## Work sequence and acceptance

| Stage | Actual capability to deliver | Completion evidence |
|---|---|---|
| S0: foundation | Separate project assembly from verified production source; real authored roster, detached rating documents, immutable revisions, shared match adapter. | Pinned Godot run reads all 48 progression players; change rating, preserve original resource and authored source; reject invalid/stale records; save and cold-reopen same draft and create detached preview; ordinary game storage denied. |
| S1: usable player editor | Searchable roster, effective four ratings (not retired legacy Velocity/Break), hands, repertoire, editable name/appearance/attributes in later schema, undo/revert, named revision browser and live preview. | Mouse/keyboard edit, save/reopen, preview a real at-bat or exhibition that consumes the edited rating, return and compare; no live Career data writes. A runnable authoring build, not a headless test alone. |
| S2: pitch, player and asset authoring | Pitch identity/repertoire, mastery and delivery, actual trajectory lab; imported/custom art and character metadata, geometry and expected asset references. | Change legal pitch, observe real physical flight and rating behavior, validate limits and unavailable references, restore prior values. Reuse existing Godot scene/asset tooling rather than invent modeling software. |
| S3: content tables and venue authoring | Equipment, sponsors, reward economics, league/difficulty and progression parameters, Workshop catalog and stadium layouts. Map each actual authority and expose guardrails before making editable. | Preview and validate cost/reward, league transition conditions and legal layouts with isolated scenarios. Never award real titles or currency in editor. |
| S4: test bench and release workflow | Start a disposable match/round, preview relevant league mode, inspect logs and ratings; save draft, diff, validate, produce versioned content patch, audit and export on existing pipeline. | Change authored data in a disposable branch, run targeted native regression, validate manifest/source signatures and unaffected original saves, create preview build and roll it back. |
| S5: handoff | Installer/launch instructions, a concise creator guide and documented recovery/versioning workflow, source and content ownership. | Owner can make a representative player/pitch/league change, test, save, export and return to prior content without an assistant or touching original Career saves. |

The working-beta checklist stays separate and must continue: unresolved
progression/Workshop acceptance, a decent game UI and Mac playtest feedback.
Do not trade away already implemented leagues, modes, equipment or Dynasty
scope to get an editor sooner. Premium presentation is deferred, not removed.
Editor authoring is not the same task as finishing progression.

## S0 implementation boundary

The first slice lives only in `tools/studio/`. It takes the actual assembled
game (including Forward catalog overlay) and adds an isolated Studio project.
The model reads `SeasonPlayerCatalog.profile` plus `ContentDB.get_player` —
the original PlayerDefinition contact/power may not equal the effective
Career starting ratings. It uses `ProgressionMatchAdapter.from_profile` to
materialize a detached real match player; legacy Velocity and Break are not
editable progression stats. The 48-player authored projection is distinct
from league-generated Scramble or Dynasty transforms, and the edit document
is not a complete gameplay fingerprint.

Initial editable fields are the four authored base ratings only (1–10).
Identity, handedness, repertoire, capacity and mastery are visible read-only.
S0 is a foundation and probe, not a finished graphical editor, runtime
integration, release patch or permission to modify an existing save.


## S1 incremental implementation

The Studio-only default scene is a searchable 48-player starting-roster
editor. It exposes four Career base ratings via bounded controls, read-only
handedness and actual repertoire/mastery, with undo/revert and immutable
save/open revisions. The Test on field action builds an eight-player
disposable `MatchState` from the same real adapter and mounts the existing
`PitchBatLab` without the SeasonApp, owner, wallet or reward callbacks.
A return control discards the test match, not the authoring draft.

Pinned Godot 4.6.3 controlled headless evidence: actual controls search and
edit Bailey Quinn, undo, save, revert and reopen, launch the real field with
the edited player as the controlled pitcher, then invoke the actual match
input handler for windup/release and observe a running pitch actor. Draft
unchanged on return; no installed Career save. Compact combined minimum
geometry fits 700×400. This is actual game-path and control evidence, not
rendered UI, mouse/controller or physical Mac approval. Identity/art and
pitch editing, friendly named revision history, safe publishing and
full creator handoff remain distinct open slices.

### S1 identity/repertoire completion candidate (2026-12-30)

The editable Studio document has a backward-compatible v2 schema. It adds
draft name, handedness, switch hitting, capacity, ordered starting pitches
and mastery, validates against the current Forward V7 provider and uses
the current V7 match/style adapter rather than historical V5 materialization.
The existing v1 rating draft ID remains exact; explicit details edits upgrade
only the detached document. The graphical roster controls support add/remove/
reorder and mastery, identity editing, undo/revert and saved revision lookup.
Window-close guards unsaved draft data, including failed write refusal.
Headless actual control tests, separate-process draft restore and real
edited-pitch launch passed. Native rendered and user-operated coverage
remains distinct. This is not a production content-publishing route, nor
approval of changed character balance. Next: dedicated pitch authoring/lab,
broader game content tables and validated export; retain the independent
working-beta gates.

### S2 first tuning model

The separate Studio pitch document is bound to the exact authored Forward V7
provider signature and 34 active conventional recipes. It preserves recipe IDs,
delivery, acquisition, rarity, fictional shape, and the original live roster
and Career data. The first eight bounded numeric fields include velocity,
spin, perforation, instability, command/execution difficulty and stamina cost.
An edited detached resource is fed to the existing aimed-flight solver, native
flight integrator and crossing simulator; no alternate physics implementation.
The immutable revisions use the separate Studio namespace and refuse stale,
invalid, nonfinite and unsupported fields. The model is foundation only: a
graphical tuning control and trajectory comparison, mastery/style-aware live
preview, broader pitch/delivery authoring and deliberate content publication
remain next. No new balance decisions are applied to the playable build.

### S2 pitch creator controls

Pitch Lab is a dedicated Studio page accessible from the roster editor.
Select an authored recipe, tune eight fields, compare the original and
draft trajectories in two actual-solver plots (side elevation and lateral
movement), change handedness, and save or reopen immutable named-by-count
revisions. The comparison shows nominal flight time and plate speed with
fixed center aim and seed; command and stamina are separate match variables.
An explicit comparison refresh avoids showing stale data when a value changes.
Undo, revert, and guarded return preserve both independent draft documents.
Actual control and shared-physics probe passed, including the compact minimum,
cancel and discard return, and exact revision reopen. Existing roster editor
and real field pitch input regression also passed. Native graphical judgment,
style/mastery-aware field authoring, asset editing and publishing remain open.

### S2 style/mastery-aware field practice

Pitch Lab now uses the selected roster draft player's actual style, a
practice mastery level and a handedness override for the chart and a
disposable single-pitch match. The exact existing V7 materializer supplies
mastery/style effects; the tuned authored velocity is scaled by its actual
materialized/authored ratio, without duplicating the runtime formulas.
Other edited fields are accepted only when unchanged by that materializer;
an unexpected future transform is refused. Normal pitch input, real launch
actor, selected pitcher, recipe, mastery, hand, and exact pace projection
passed in the controlled field probe. Return preserves both documents and
never grants a pitch or Career reward. These are testable creative controls,
not a content publication or real-career balance pass.

### S3 first economic authoring model

The price-draft model reads the 60 Gear and Sponsor identities from the real
ownership catalog and requires exact corresponding authored prices and
identity descriptions. Prices are detached integer drafts (0–500 Cash);
existing effect descriptions, category, rarity, resale and capacity rules
remain the actual authored values. The trial uses the native SeasonOwnership
ledger on a disposable empty ordinary loadout, with explicit hypothetical
win/loss rewards, stock, purchase quote, receipt and actual resale rule. It
does not claim actual availability or earned eligibility, or evaluate sponsor
performance effects. The original catalog is unchanged. Price revisions are
content-addressed and isolated; Studio has no Career wallet or save access.
Graphical price controls and later distinct rule/venue authorship remain.

### S3 price creator controls

Economy is a separate Studio page with all 60 actual Gear/Sponsor
identities, category and name search, original effect text, and bounded
integer price edits. The native disposable ledger compares original and
proposed purchase cost, remaining Cash, receipt and allowed resale against
a chosen hypothetical Base budget. A changed selection clears stale trial
output. Undo/revert, immutable revision browsing, and guarded return retain
the independent roster. This is controlled practice pricing, not a grant
of actual Shop eligibility or editable production sponsor effects.

### Portable workspace foundation

A workspace is a strictly validated, content-addressed JSON proposal
combining the actual roster, pitch and price documents against each exact
authored base. It contains no earned state or player-save data. A
deterministic domain/item/field diff compares the current authored values
with the draft. The combined detached match uses the real roster adapter
and edited mastered pitch recipes for all affected players, while the
price trial uses the independent actual ownership ledger. Stale
component identities are refused. This is a portable authoring handoff,
not a runtime content-publishing package, migration or permission to
apply balance changes. The user-facing workspace picker, diff and field
preview are next.

### Workspace review and practice controls

The Workspace page selects actual saved roster, pitch and price revisions
or the authored baseline/current roster draft, displays each domain/item
field's before-and-after values, and supports immutable workspace save/open
and validated import of a portable workspace JSON chosen by the owner.
The saved-workspace folder is accessible from the editor. Combined field
preview applies the selected roster and pitch drafts to the same real
match runtime without wiring a season owner. Actual UI controls, three
domain edits, real pitch launch, exact portable import/reopen and return
to the unchanged independent roster passed. Compact main and workspace
minimum sizes passed. This is a usable proposal handoff foundation;
production content commit/export, migration, and native visual sign-off
remain separately gated.

### S3 venue model and real field practice

The yard draft starts from the actual modern new-club ledger, including
the rough property and fixed salvage car. Scope is three existing starter
copies: backstop chair, cone and woven chair, on the original authored
sites/orientations. The fixed car consumes all four live units, so
placing additional live props before clearance is refused by the real
ledger. Cleared-yard design uses an explicitly hypothetical 190-Credit
trial; the actual clearance transaction consumes all of it, and no
Career record or earned currency is produced. Draft/apply uses the
existing native layout authority, exact captured snapshot and real
field mounting. Actual controlled probe passed all three placed copy
IDs, real pitch launch, invalid site/yaw/duplicate rejection, exact
saved draft. Broader Workshop catalog/design controls and custom
assets remain next, rather than inventing an alternate stadium engine.

### Venue Lab controls

The Studio module selector keeps the main navigation compact and opens a
starter Venue Lab. Choose the receiver, cone and chair authored sites and
quarter-turn orientation, explicitly select the hypothetical cleared-yard
practice scenario, see the live-unit budget and actual site diagram, save
or restore a validated yard revision, and test the real mounted property
in the existing field. The control probe passed exact placement IDs,
invalid duplicate-site refusal without losing the draft, actual pitch
flight, save/reopen and return to the unchanged roster. No club purchase,
currency, earned unlock, or production stadium change is made. Broader
Workshop objects, stadium geometry/asset authoring and visual assessment
remain independent follow-on work.

### S3 league/difficulty policy authoring model

The Studio League document exposes all nine leagues and five tiers
(45 actual rule projections), current prerequisite, capacity,
tier sponsor terms and pair-sweep bonus. The existing Standard build
economy and named-League captures remain distinct. Legal score scenarios
use the real base-income function (including Earnings margin bounds)
without inventing a Career result or granting entitlement. The author
can draft bounded winner/loser Cash deltas for each league/tier and
compare current base income with proposed income; this is a proposal,
not a modified payout table, sponsor/season settlement or published
game change. The document is bound to exact rule source hashes, rejects
stale or negative-payout proposals and retains immutable separate
Studio revisions. Controlled checks exercised all 45 win/loss profiles,
Earnings, Sponsorship, Equipment capacity and Doubleheader bonus.

The League Rules Lab exposes all 45 profiles through two actual selectors.
It shows authored prerequisites, capacity, tier sponsor rule and pair
bonus, compares actual base income versus proposed winner/loser deltas
for a chosen legal score, and refuses ties and negative-payout edits.
Undo, revert, immutable price-rule revisions and guarded return work
with the independent Studio roster. Controlled actual UI tests passed
Earnings D3 win and loss, stale invalid score, save/reopen and cancel.
No production league rule was changed; actual earned admission,
specialized payout/settlement, and balancing remain separate gates.

### Separate stock package qualification

`python3 -B tools/studio/build_studio.py --godot <the pinned Linux editor> --output <new directory>`
builds a portable Studio resource pack. On macOS use the pinned
`--mac-editor-archive` and `--templates` options to export a universal
standalone application with its own bundle ID and Studio-only data directory.
It uses the existing official Godot 4.6.3 toolchain, not a new engine.
The build prunes Studio test scenes and historical tests not needed by source,
does not include the assembly receipt, and verifies exact packed source bytes,
the six actual module controls, all four real catalogs, the venue and combined
workspace baselines, and refusal of the installed Career writer features.
Local isolated Linux stock pack audit passed with 3,141 source resources and
48 players, 34 pitches, 60 prices and 45 league profiles. The dedicated
Mac Intel workflow verifies universal bundle and LaunchServices boot, without
uploading an application, save, or screenshot. Native Intel launch and
profile audit ultimately passed on recovery `45fbf76` (run 52713377167):
exact 3,141 resources, six modules, universal engine and PCK, ad-hoc signed
LaunchServices boot/exit, 33 valid shader caches and one checksummed
pipeline cache, no Career file or draft. The earlier two jobs stopped at
the clean-profile audit; neither was a full pass. The later construction
browser was tested separately on Linux. The latest Studio was rebuilt on
Apple Silicon (run 52811419378, recovery `d023b97`) with the identical
3,143-resource PCK and new seven-file signed archive, and the exact
extracted archive passed LaunchServices and cache-only profile audit.
The private decrypted ZIP (65,125,975 bytes; SHA-256
`a8875ad9b8326cb21939c037502da6f5c17bf7cb9230bc3e79631878ac311ac4`)
was delivered after checksum and owner-only permission verification.
No raw app, save or profile was uploaded publicly. The separate game
was also delivered after the Intel run 52790064466 passed; the Studio
draft tools do not modify it. Production publishing is a separate gate.

### Five-domain workspace v2

New workspaces can combine roster, pitch, shop prices, starter yard and league
payout proposals. Existing v1 revisions retain their original serialized
bytes, revision hash and three-component behavior. Selecting an additional
venue or league component explicitly extends a detached v1 proposal without
overwriting its saved revision. The combined field preview uses the actual
yard ledger and mount with the edited roster and pitch recipes; shop price
and league base reward trials are separate, and no season income is credited.
The revision review includes the individual yard placement fields and league
win/loss deltas. Existing independent revisions remain read-only inputs.

Pinned isolated Godot tests confirmed ten changes across all five domains,
three actual mounted starter objects, a live selected pitch release, combined
edited player/recipe, independent price and Earnings D3 reward trials,
stale-component refusal, immutable v1/v2 revisions and cold reopen of both.
Actual Workspace controls, compact geometry, import/reopen, component removal
and return to the unchanged independent roster all passed. Native visual
qualification and production content publishing are not implied.

### Construction register and detached cost review

Venue Lab also exposes a searchable, collapsible construction register:
the actual 101 standard rows, two standard extensions, the separately
owned electronic scoreboard and eight exact low/tall wall-piece variants
(112 rows). Authored requirements and blueprint/copy/style prices are
visible. The owner can compare the exact fresh-club restriction against
a clearly marked hypothetical requirement-met quote, from one to twenty
copies. Repeat quotes use the actual detached proposed stock from the
first quote, not arithmetic pretending a blueprint has been purchased.
Trophies remain earned-only; style entitlements cannot be purchased twice.
No draft layout, wallet, access or Career save is changed by this browser.

Pinned Godot controlled verification: all 112 entries exercised through
their real stock/scoreboard/wall-piece quote authority, with exact
first/repeat or earned-only outcomes. Four yard light poles cost
560 Credits including a 300-Credit blueprint, four more cost 260;
electronic scoreboard pair 860 then 320; two low pieces 390 then 30.
The real Venue Lab controls passed search, locked/requirement-met quote,
quantity, no-results and collapse without modifying the yard; existing
starter yard field and pitch tests remained passing. This is a cost and
requirement workbench, not a completed all-asset placement or publishing
feature. Individual specialized fixture-kit components still require
their authoring tools.

### First source-review compiler (not a publisher)

Workspace now has **Export roster source review** and **Show source reviews**.
The first supported compile domain is the four authored base ratings. An
entire workspace with any unsupported names, repertoire, pitch, price, yard
or league change is refused, never silently reduced to the supported subset.
The export binds the full workspace revision, exact authoritative source
path, prior and candidate SHA-256 hashes, before/after field changes and
the proposed source text in one immutable review-only JSON in the Studio
namespace. The existing source and game remain untouched. A changed or
ambiguous source row is refused rather than rewritten approximately.

A release integration must still verify that exact original source hash,
validate every generated changed field in a separate assembly, review the
gameplay identity and historical save-reading policy, regenerate only
reviewed content manifests, audit and verify the recovery-branch checkpoint,
and export a distinct playable candidate. Never automatically apply such
a proposal to the installed game. Prior builds/saves remain available;
publishing the other domains and a complete developer-operated release
and rollback workflow remain separate work.

Pinned Godot controlled evidence: actual Workspace control exported a
single Bailey Quinn Contact change (2 to 10, test-only), refused the mixed
five-domain draft without partial output, and left the original source bytes
unchanged. The immutable source-review hash was checked; applying its exact
one-row delta only to a fresh disposable assembled project imported without
script errors. A separate process read the real catalog's 48 profiles and
the actual detached player consumed the new Contact value, while the old
workspace was correctly refused by the new authored identity. No Career
file was created. This validates the first source-review compiler, not a
published content version or a production-compatible save migration.

### Self-contained source review and staged test (v2)

New source reviews include the exact canonical workspace document, not just
its revision hash. The verifier rebuilds the entire candidate from that
workspace and the actual clean source, then requires byte-for-byte equality.
Changing the proposed text, destination or workspace ID refuses the review;
a v1 review remains stored but must be re-exported from its original workspace
before staging. No untrusted review can choose its write target.

Developer-operated staging uses, for example, the pinned editor and a
new directory outside the checkout:

```sh
python3 -B tools/studio/stage_source_candidate.py \
  --review <exported-v2-review.json> --output <new-output-directory> \
  --godot <pinned-linux-godot-4.6.3>
```

On Mac substitute `--mac-editor-archive <pinned-official-mac-editor.zip>`.
The stage tool checks a clean source revision/tree, builds a new isolated
Studio assembly, runs the real review verifier and compares regenerated
bytes, modifies only the hard-coded candidate path in that scratch project,
reimports the actual engine and checks the new authored rating and rejection
of the old workspace. It writes a qualification receipt only after success.
It does not commit, package an installed game, mutate any user's save,
or approve a changed gameplay identity. Export and release are subsequent
reviewed tasks.

Controlled evidence: Workspace v2 exported an exact self-contained review,
refused tampered code, target and workspace ID; actual staged CLI recompiled
the review byte-exactly from a separate clean test checkout, imported the
single verified rating change and read the real 48-player catalog and
detached PlayerDefinition. The prior workspace was refused. v1, dirty
checkout and symlink input refused before creating an output. No original
source, app, profile or saves were changed. These were synthetic ratings,
not a proposal to retune the published roster.

### Single-player identity source-review route

The v2 review compiler also accepts one player's name, batting hand,
throwing hand and switch-hitter flag as an identity-only review. It finds
the actual authored PlayerDefinition resource through ContentDB, requires
one explicit stable ID and one exact property line for every changed
field, and writes a reviewed candidate with those fields only. Existing
rating-only v2 reviews retain their byte-identical format. Unsupported
repertoire/capacity changes, other domains, multiple identity resources
or combined rating and identity proposals are refused as a unit; their
workspace drafts remain intact.

The staged test accepts the fixed roster table or the independently
recompiled direct player resource, validates the path's exact source and
candidate hashes, and checks the resource and the actual detached game
player after a fresh import. No external review can pick an arbitrary
path or inject source, and no existing app or saved Career is altered.
This is still not a production publisher: player/pitch/price/catalog
versioning and compatibility are separate release decisions.

Pinned controlled verification: the actual Workspace test emitted the
same previously verified rating-only review hash, and generated a
separate four-field identity review (synthetic name with literal quotes,
bats, throws and switch flag). The original resource remained unchanged;
a combined rating/identity workspace was refused. Both exact reviews
independently recompiled and staged in separate fresh isolated assemblies.
The engine imported both; all 48 authored profiles remained readable, each
changed field reached the actual detached player, stale workspace refused,
and neither stage wrote an installed Career. These test-only changes were
not published.

### Whole-roster review (v3)

For practical roster-building, the compiler now supports one atomic review
with any combination of the four authored ratings and the four supported
identity fields across the actual starting-roster players. One-target
reviews retain the exact v2 format. Multi-target reviews use v3: a single
canonical Workspace, one complete field diff, and a sorted set of unique
source patches (prior hash, candidate hash and source text per target).
The independent staging tool regenerates the entire review byte-for-byte,
verifies every target and hash before writing any candidate source in its
disposable assembly, then imports once and checks the actual detached
players against each reviewed field. A qualification receipt records all
targets only if they all qualify. Unsupported repertoire, capacity, pitch,
economy, venue and league edits still refuse the whole review rather than
silently applying a subset. The source review is not a release or a
production save migration; the separate content-versioning and rollback
prerequisites remain.

Pinned control and staging evidence: the previous rating and identity v2
review hashes remained byte-identical. The new synthetic mixed Workspace
produced six changed fields across the authoritative rating table and two
direct PlayerDefinition resources. The actual editor refused removal of a
target, an unrelated target path, and changed secondary source text. A
separate clean checkout regenerated the exact v3 review, imported all three
candidate sources, verified the actual 48-player catalog and both detached
players, and refused the stale Workspace without a Career write. The
historical identity v2 review was separately staged and passed the same
actual-resource and stale-workspace gate. Original roster and game source
were unchanged; these test values are not tuning recommendations.


### First reviewed exhibition build and rollback

The bounded builder in `tools/review_preview/` packages exactly one
independently regenerated roster-rating review into a uniquely named,
revision-bound exhibition with its own app identity and data namespace.
The actual reviewed source is applied before export, not patched into
an installed app or substituted into a live Career. The built exhibition
shows the before/after rating, mounts the actual match roster, plays on
the real field, and returns to its own screen. Its profile cannot use
the Studio draft writer or installed Career admission. A separate
developer-operated build is still required; a stale, mixed, or
unsupported review is refused without a partial release.

Native Intel Mac qualification 52749113304 (source `39f78ea`) passed the
full bounded sequence from the exported original Studio: Bailey's
synthetic Contact 2→10 through the actual controls, real field, exact
save/reopen and one-line source review; independent recompile and
staging; a distinct universal 3,122-resource reviewed exhibition
package, actual reviewed player and real pitch; real LaunchServices
launch; and a cold return to the original exported Studio with Contact
2, the exact saved draft, and unchanged original pack and review bytes.
The exhibition profile held only the validated graphics caches, no
Career or Studio draft. The baseline pack was
`e23395498f11dce970885ad85f932fa476aaed888cd189660f1dc41550b73a0f`;
preview pack was
`2caafdee41a5ec51935b25d04955b8da9132f3745d309743f6317b0dd8b26fe4`.
These synthetic QA changes are not recommendations for player balance.
No preview app, review or profile was uploaded.

This proves a reversible first authoring-build slice, not a whole
Career-enabled modified game, production saved-content compatibility,
an automated owner-operated release button, all editing domains, or
physical owner acceptance. The qualified game and Studio are now in the
owner's hands; use one actual chosen edit to exercise this workflow
rather than expanding the release surface in advance of feedback.


### Pitching rating reviewed-build correction

The existing rating editor and source-review compiler accept Pitching as one
of the four current Career ratings. The reviewed-source application and
exhibition verifier previously looked for a nonexistent PlayerDefinition
property named "pitching"; the exact existing match adapter instead maps
this rating onto both command (control) and stamina. All three reviewed-build
validation sites now use one shared Studio predicate, which requires both
values to match for Pitching and retains the exact other three rating checks.
A mismatched stamina, a wrong value or retired Velocity field is refused.
No player definition, authored starting rating, game save or release schema
has changed.

The isolated current Studio editor changed a synthetic Bailey Quinn Pitching
rating from 4 to 10, mounted the actual field with both control and stamina
at 10, saved/reopened the revision and emitted an exact single-rating
source review (SHA-256 `f9d5626a6709086bddf3f397ad6aecc5393be7d59b6152de711840dd654cdbe6`).
All 48 roster profiles, the four materialized rating checks and mismatch
refusal passed. A separate process independently regenerated the exact
review and a separate candidate assembly applied only its verified rating
table. The real 48-player catalog and actual detached Pitching values
passed; the old workspace was refused, no installed Career write. The
review remains synthetic, not a tuning recommendation. The previous Contact review proof stays valid; the distinct
native workflow now qualifies Pitching and cold return to the unchanged
original rating of 4. Production publishing remains unavailable.

Native qualification for this correction completed on 5492dc7.
Apple Silicon stock Studio run 52924154834 (job 163851122406) passed 3,145 exact packed
sources, the existing authoring controls, signed seven-file ZIP and
actual extracted LaunchServices launch. The 65,145,100-byte ZIP
SHA-256 was 7d94928d1de65e3f35ea9faf76a577d06797741a1fce4d6396430cda71ba29cd.
Distinct reviewed-exhibition run 52924154820 (job 163851122042) used the
actual exported creator to edit Pitching 4→10, save/reopen, independently
regenerate the review and stage the verified roster; the 3,124-resource
preview mounted the actual reviewed pitcher and released a real pitch.
Its pack SHA-256 was
98082eed4dc83a23e31d7c330a53eefe76a0bfcb1d247f444b903d471e9afb7e.
Native LaunchServices and cold return to original Pitching 4, exact
saved draft Pitching 10, unchanged original pack and review bytes all
passed. Both artifact inventories were empty, no transfer or Career
write. This fixes an existing supported rating-preview route, not a
new production publisher or balance edit.

### Workspace wording correction (December 31)

The Workspace now describes the already-supported multi-player ratings and
identity review instead of incorrectly limiting it to a single player.
Unsupported pitch, economy, league, park and other roster fields remain in
saved drafts; they are not partially exported. The separate playable
exhibition is still bounded to one rating change. The scope and unsupported
review messages are visible in plain language, with an explicit reminder
that the original game is unchanged.

A fresh current-source isolated Studio assembly passed the full Workspace
control probe, including the visible help and refusal text, exact single
and multi-target review regeneration/tamper refusal, actual combined
field pitch, save/import/reopen, original roster preservation and no
installed Career save. The result was zero failures, headless (not a new
native visual acceptance). No compiler, review format, authored content,
production game or save rule changed.


### Descriptive saved Workspace revisions (January 1)

Saved Workspace and component selectors now show the first changed
player, pitch, price, yard or league item and its actual change. For
example, Bailey Quinn · Contact 2→8 and Bailey Quinn · Contact 2→9 are
distinct even though each has one change. Larger proposals show a
remaining-change count and short revision fingerprint; the full exact
content-addressed identifier stays in the control metadata. Component
captions are derived from the already validated saved document and
cached by immutable revision for the current Studio session. No file
name, revision ID, draft schema, source review or gameplay rule changes.

The pinned Godot 4.6.3 isolated Workspace control test passed with zero
failures. It saved/opened two same-count Workspace revisions and two
independent same-count roster revisions through the real selectors,
reopened the original mixed workspace exactly, and retained previous
field-preview and review-scope controls. No installed Career save was
created. Native stock packaging and physical owner feedback remain
separate; no new Studio app was transferred.
