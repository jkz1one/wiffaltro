# Presentation changes and save continuity

Use the same authored Career Forward baseline for both exports. These
checks read the mounted build's actual gameplay and player identities,
not Git SHAs or the package file hash. No Career save is opened or created.

1. Start the baseline pack with Godot 4.6.3, in a fresh isolated home
   and XDG directories with a parent named `wiffaltro-ui-identity.*`.
   Set `WIFFALTRO_ISOLATED_TEST=1` and run:
   `godot --headless --main-pack baseline/Wiffaltro.pck --script check.gd`
2. Copy the two digests from the result. Run the same check after the
   UI-only export, changing the pack and adding:
   `-- GAMEPLAY_DIGEST PLAYER_DIGEST`
3. Both identities must remain identical for a presentation-only change.
   A mismatch is a stop signal, not permission to relabel a save, change
   the archived result, or remove files from the gameplay contract.
   Continue and actual visual playtesting are separate release checks.

For the installed Career UI, use the owner menu and presentation themes
rather than changing the old general-league menu indiscriminately. The
gameplay signature tracks the general-league menu. Inspect the actual
baseline and rerun the check before publishing regardless of file names.
