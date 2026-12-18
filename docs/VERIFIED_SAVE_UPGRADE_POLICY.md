# Verified save upgrades: release audit and test gates

The pack audit is an unsigned comparison, not a compatibility grant. It reads
only the two artifact sets (engine, PCK and launcher) and writes a deterministic
report. It neither loads a save nor creates a signature.

Run `python tools/audit_successor_upgrade_pair.py --help` for the six artifact
arguments. The PCK input may be an exact lossless gzip copy. Unsupported pack
formats or malformed data fail the audit. Engine, launcher, executable resource,
validation, or unclassified changes default to full verification. Test-only QA
changes do not qualify a release. Asset-looking changes still require review:
assets can affect collision, rules, and validation.

A future qualified pair must explicitly bind the exact old and new artifact
identities, direction, and validation contract under a release trust root.
The signed approval is separate from the audit, with no signing secrets in
the checkout or distributed bundle. Absent, unknown, or rejected approval
uses the existing strict verifier. Even an approved pair must restore the
normal state and authenticate the exact local profile, save and archive
against the existing verified checkpoint. Imports cannot acquire local
verified status without full verification.

The offline prototype in `tools/save_upgrade_release_pair.gd` verifies one
strict Linux x86-64 Doubleheader D1 opening-hold contract. It uses
[Godot's built-in SHA-256 signature verifier](https://docs.godotengine.org/en/4.6/classes/class_crypto.html)
with a public-only release key. It signs nothing, has no trust key bundled, and
is not called by the runtime. The approval binds the old and new launcher,
engine, and pack, in order. Successful approval is not a save verdict and
must never replace the old and new validators. The companion test uses only
ephemeral in-memory keys. No macOS contract or production approval exists here.

The installation gate in `tools/save_upgrade_installed_gate.gd` measures the
running Linux package's six artifact files from a fixed layout; it does not
accept an artifact identity or a path from a save or the menu. The public key
belongs in the new PCK. The old package and detached approval and signature
belong under `save-compat/doubleheader-d1-v1` beside the new package, so signing
does not change the PCK being signed. Missing or rejected approval grants
nothing. Only the normal full strict reader remains eligible at that point.
This gate is not mounted by the current game; no release key is supplied.
The next native integration must pin regular, non-replaceable installed
artifacts for the actual worker launch. Measurement alone is not a native
file lease, a verified archive, a save verdict, or a reason to write a profile.

The optional Linux launcher dispatch is built only when both forward career
and `WIFFALTRO_COMPAT_READER` are selected (requires `libcrypto`). It accepts
only the measured old identities and an existing bounded read ticket from
the actual installed game process holding its native owner lock. A separate
already-staged private archive is locked before the legacy verifier starts;
it receives no live profile access through the inherited career descriptor.
The stock export disallows `--main-pack`, so the native helper executes the
verified old engine descriptor and checks the fixed installed sibling PCK and
its directory pins before and after the read. This is an installed-package
integrity check, not a sandbox against the owner of the installation. A
caller must ignore even apparently valid child output on nonzero exit.
The opt-in native staging command copies the two exact owner slots and three
content-addressed history pages into a private, fsynced staging directory and
publishes it without replacement. It never changes the active slots; a stale
or blocked attempt must not promote staged files. The game must establish the
signed pair and eligible D1 source before calling this command. The existing
archive is never automatically replaced, and the old reader still verifies
the staged contents independently. The normal builder and Continue still do
not enable this compatibility path, and no release key is installed.

Before enabling release use, test an approved A → B with no play or save, then
B → C. Confirm that any local checkpoint renewal happens only after successful
restore and verification of both slots and all archive pages. Interrupt
renewal before the atomic replacement and check that the original save is
recoverable. Also test jumping directly from A to C with no approval for that
pair: it must choose strict verification. Use the same disposable backed-up
profile and record which build the local proof actually binds. Linux results
do not qualify a Mac package.

## Portable QA input preflight

Before starting a multi-minute installed synthetic replay, run
`python3 tools/verify_successor_qa_bundle.py --help`. Supply the SHA-256
of the independently verified ZIP, both exact committed slots and every
required archive page from the existing custody record. The default check reads but
never extracts or writes a bundle. It refuses a missing or mismatched member,
an extra file, a duplicate, or an in-progress staged save. Do not substitute
a different page from the same season. An optional receipt is informational;
the preflight does not trust claims inside it, discover required pins or admit
a save to the game. Passing it is not a release approval, game verification,
or permission to transfer the archive.

For an ordinary Dugout D1 primary, add `--dugout-d1-runtime-catalog` with the
gameplay fingerprint measured independently in the exact target build. This
optional preflight checks the primary stamp after its byte pin. A mismatch
means this archived primary cannot be used to test current ordinary Continue
as-is. A match is not proof that its archive pages, history or backup can
reopen; still run the normal game validator. Never use an archive's own
fingerprint as evidence of the target runtime or change a stamp to pass.


After the exact pins are confirmed, the optional `--make-isolated-profile`
stages just the two slots and pinned pages in a new private Linux QA data
root. Receipts are never installed. Pass the returned
`isolated_xdg_data_home` as `XDG_DATA_HOME` only to the isolated Forward
qualification launcher; the helper cannot target an existing profile.
It removes the fresh output on a detected error. Original bundle bytes
and any previously used profile are unchanged. Successful staging is not
game validation. Remove the disposable profile after keeping authorized
test evidence; use the normal installed Continue flow for the check.
