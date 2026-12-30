# Studio S0/S1 (creator roster editor and disposable field preview)

`python3 -B tools/studio/assemble_studio.py /tmp/new-wiffaltro-studio` creates
a **new** project, using the same source assembly and Forward overlay as
the game. It copies no profile, cache or save. The Studio entry point is
the searchable roster editor. The application name and custom
user-data namespace are distinct from the playable Career.

Use the verified Godot 4.6.3 editor binary, a fresh HOME and XDG data, config
and cache directories. Import the assembled project and open its default main
scene to edit four ratings, undo/revert, save/open a draft and test on the real
field. For automated qualification, run
`res://studio/roster_probe.tscn`, then a second process with
`-- --reopen <STUDIO_REVISION hash>`. Do not point Godot or this assembler
at a real player's save directory. Studio stores only content-addressed draft
JSON in its own project namespace. No installed Career save or authored
Resource is written, and no changes are activated in production.

The draft schema binds the roster projection and existing authored table
signature, not a full game/replay identity. Integer normalization is explicit
after JSON decode. Pending write files are not valid revisions. The current
storage assumes a single active Studio process; a multi-process workbench
will require separate ownership control before distribution. Run `res://studio/editor_probe.tscn` for the actual controls, search, edited
rating, undo/revert, revision browser, mounted real match and pitch input
launch; returns without a committed Career result. The current editor probe
is headless. Native rendered visual, physical Mac and user-operated acceptance
are separate. Next: extend identity/repertoire editing and versioned authoring
workflow; no production content patch is published by this tool.

The editor visibly distinguishes unsaved changes, and window-close with a
dirty draft offers Save & close, Cancel (safe default), or an explicit
Discard draft & close. Failed saves keep both the draft and application
open; Cancel does not change the draft. Revision choices display changed
player names and a short immutable ID rather than requiring memorized
hashes. Current tests exercise actual dialog button signals and refusal of
an interrupted-write path in an isolated profile. Native mouse/controller
and visual acceptance remain separate; no mutable revision index was added.
