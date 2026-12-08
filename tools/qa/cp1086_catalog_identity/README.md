# CP1086: pitch-proof catalog identity gate

This is a QA-only overlay, not a production edit or an upgrade grant. Run it on
disposable copies of the reviewed forward Linux export project from recovery
commit eb765c700a27c3a2df665d1486f84f2298740c17. Do not run in an installed
profile. Leave both production manifests and the reviewed builder unchanged.

Use two isolated stages under /tmp/wiffaltro-cp1086 with separate HOME and
XDG roots. In both, stage entry.gd.txt and entry.tscn.txt (strip only the .txt
suffix) at res://cp372_pitch_differential/ and point the QA project main scene
there. Use the same pinned Godot 4.6.3 Linux vendor editor, export template,
forward feature, and pinned raw authored config as the reviewed build. Do not
install a launcher or point at a player profile. The second stage alone
applies eligibility-overlay.patch to the assembled source. It preserves the
public proof entry points inherited by Dynasty. It scopes exact Boolean
answers and the list bound to one proof, never recipes or serialized trust.

Boot each QA pack from a new process with a single output path (after --).
Then boot both again with their own output path and the other stage's output
as the second argument. Use paths inside /tmp/wiffaltro-cp1086. Same-catalog
synthetic proofs must pass in both. Cross-catalog proof and descriptor must
fail in both, even when projected rows and unlock IDs match. Compare each
stage's two outputs byte-for-byte. No player or archive save inputs are used.
Inspect PCK entries independently: both have 3,109 entries and only the
eligibility script content differs for this paired setup.

Both directions passed on Linux. The optimization changes verified catalog
identity despite matching projected proof rows and three unlock IDs. It must
not replace the current catalog in place. Preserve the exact reader for older
evidence; a new release/version needs fresh native round qualification and
actual isolated old-save compatibility. No full save import, payout, migration
or macOS qualification is implied.
