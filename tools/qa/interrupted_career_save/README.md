# Native interrupted-career quarantine contract

The filesystem tests below run without Godot. The installed forward Linux
career also offers **Reopen Last Complete Save** after Continue verifies
an eligible primary. This does not recover a missing or corrupt primary.
Generic first-season Standard and Dugout Base are eligible; other installed
and archived careers still refuse interrupted writes without changing them.
The command is restricted to the installed game process holding the same
profile lock. It has no independent user-facing command or path option.

The committed primary remains authoritative. After a failed write we may have
an incomplete primary stage, an incomplete backup stage, or both. A recovery
action must never promote their bytes, delete them, replace either committed
slot, or use the previous slot as the new primary without a separate recovery
policy. Test-derived saves must never be copied into a real profile.

The installed caller must hold the exact native profile writer lock,
strictly verify the exact primary and its archive using the normal authority,
and require explicit player intent before moving anything. Recheck the pinned
snapshot before each move. The native component accepts the already-open
private directory and fixed installed names only. It preserves a stage under
a distinct, non-overwriting name and reports both “not moved” and “moved,
not yet verified.” With two stages there can be a partial recovery; retain
all evidence, refresh the pins, and never report Continue as restored until
both stages clear and a normal read verifies. These checks assume cooperation
by processes that write this profile; they do not guarantee protection
against arbitrary concurrent writes by another process under the same account.

Use [Linux renameat2](https://man7.org/linux/man-pages/man2/renameat2.2.html)
for non-clobbering movement and [fsync](https://man7.org/linux/man-pages/man2/fsync.2.html)
for the stage and its directory entry. Refuse unsupported filesystems; do
not substitute an overwriting rename. The API remains Linux-specific until
target Mac behavior is independently qualified. No actual power-loss behavior
has been established.

From the repository root, pass a new disposable fixture directory of mode
0700 (not an installed game profile):

```sh
work=$(mktemp -d)
mkdir -m 700 "$work/fixture"
cc -std=c17 -Wall -Wextra -Werror -Wconversion -pedantic -O2 \
  tools/qa/interrupted_career_save/quarantine_test.c -Wl,--wrap=fsync \
  -o "$work/check"
"$work/check" "$work/fixture"
```

The test covers invalid name, stale pins, collision, preservation of both
committed slots, two independent stages, empty stages, nonregular and linked
objects, oversize and nonprivate paths, and a simulated sync error after the
rename. It does not exercise Godot admission, player UI or payout.

## Installed Dugout Base regression

Use the audited test-only bootstrap driver `dugout_primary_driver.gd.txt`
with native Linux owner/worker routing and an isolated privately verified
synthetic first Dugout Base paid opener. Copy only the two exact committed
slots to a new `/tmp/wiffaltro-dugout-interrupted-proof.*` profile. Use
`fixture-only unfinished primary` as the complete primary stage bytes
and `fixture-only unfinished backup` as the complete backup stage bytes.

In mode `review`, Continue must offer Reopen Last Complete Save without
changing any committed or staged file. The explicit button archives both
test stages and opens the same three scores and 12 Season Cash. In a new
process with that exact profile, mode `cold` verifies both committed slots
and both quarantined stage bodies unchanged. No match is replayed or paid
again. This does not admit a missing/corrupt primary, an older catalog,
a later-season archive, or a Mac runtime.

## Read-only backup verification for a missing or unreadable primary

A separate Linux probe checks the same installed owner lock, requires
the exact private previous slot and no staged write, and does not write
anything. The game only tries it if the primary envelope is missing or
unreadable. An intact primary on a different gameplay version retains its
existing mismatch notice; the backup never silently replaces it.

Use `backup_preview_driver.gd.txt` only in an isolated native Linux QA
export. For each mode, set `WIFFALTRO_QA_PINS` to the expected SHA-256
pair (empty for an absent slot) and `WIFFALTRO_QA_CAMPAIGN_MODE` to:

- `corrupt` or `missing`: respectively invalid primary bytes or no primary,
  with the exact paid first-season Dugout Base fixture as the backup.
- `invalid_backup`: absent primary and invalid backup bytes.
- `intact`: the exact working first-season Dugout Base committed pair.
- `older`: both exact slots from the incompatible older Standard fixture.

Every case preserves both slots, including absences. The first two show
what the verified prior round retained; they do not restore the backup or
enable gameplay from it. The other cases never offer a backup notice.

## Restore into an empty primary slot

When a first-season Standard or Dugout Base primary is missing and the
exact backup passes the read-only review, the user can explicitly choose
Restore Verified Backup. Cancel leaves the files alone. The native
Linux launcher checks the same writer lock and reviewed file pins, copies
the backup into a new private stage, syncs it, and publishes into the empty
primary name with non-overwriting rename. It then confirms the resulting
primary and backup. Any existing primary, including an unreadable primary,
is never overwritten by this action. Keep the backup unchanged; a late
sync failure is reported as uncertain, not retried as a replacement.

Use `missing_primary_driver.gd.txt` only in the installed Linux QA export
on an isolated `/tmp/wiffaltro-missing-restore.*` profile. The fixture is the
exact synthetic first Dugout Base paid opener staged as the backup. With
no primary, run mode `restore` to check Cancel, explicit confirmation,
normal Continue and duplicate confirmation. Run `cold` in a new process
on the restored test profile. On a separate missing-primary copy, mode
`stale` inserts a competing test primary after the confirmation was opened;
it must remain untouched. Mode `corrupt` starts with a present, unreadable
test primary and verifies that no restore action appears. None of these
checks advance a match, change payouts, or qualify later archive families
or the Mac launcher.

## Restore a verifiably unreadable primary, keeping the original

A recognized installed envelope with an invalid checksum can also offer
Restore Verified Backup. An intact envelope that the current gameplay
version cannot reopen is not a corrupt-save candidate, and an unrecognized
file is not replaced. The exact current primary and verified backup are
rechecked at confirmation. Linux atomically exchanges the private backup
copy with the unreadable primary, leaving the original under a separate
`wiffaltro-recovery-…-unreadable.stage` name. It validates the archival
inode and bytes, keeps the backup, and uses normal Continue. A late sync
failure is not presented as confirmed recovery. Do not retry a different
rename or delete an original. This still covers only the supported
first-season ordinary Standard and Dugout Base shape.

Use `unreadable_primary_driver.gd.txt` only with the isolated native Linux
QA export. Hold the exact paid synthetic Dugout Base opener as backup and
flip one body byte of an independent copy placed in the primary slot,
keeping the old envelope header/checksum. The `restore` and `cold` modes
check explicit confirmation, exact original preservation and normal
Continue in a separate process. `stale` simulates a changed primary after
opening confirmation, `unknown` uses a primary with no recognized
envelope, and `older` uses an intact but incompatible Standard primary.
`missing` verifies that the original no-overwrite copy path still works.
Pass the starting exact slot SHA-256 pair as `WIFFALTRO_QA_PINS` and the
damaged copy's SHA-256 as `WIFFALTRO_QA_ORIGINAL_DIGEST`. No tests advance
play or qualify remembered archives, original profiles, or macOS.
