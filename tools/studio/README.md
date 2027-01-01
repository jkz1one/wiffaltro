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

### Authored identity/repertoire document v2

The Studio data model now deliberately binds new drafts to the existing
roster digest and current Forward V7 pitch-provider signature. It uses
the actual successor V7 match adapter (including pitch-style materialization),
not the older V5 progression adapter. V1 rating documents retain their
exact stored bytes and revision identifiers; a details edit explicitly
upgrades a detached v1 document to v2 without replacing the original.

New draft details are name (1–40 printable characters), batting and
throwing hand, switch hitting, pitch capacity (1–8), ordered active pitch
IDs and mastery (1–5). Only the current active conventional recipe catalog
is offered to authored starting profiles; retired IDs, aliases, reserved
exotics, duplicate recipes, and invalid capacity/mastery are refused.
The detached result updates the real match definition, not the authored
ContentDB object. Catalog identity/options are cached for the lifetime of
one immutable-source Studio session; relaunch after changing authored
source. The publishing workflow will separately check source identity.
Physical creative balancing remains unapproved; this schema is only draft
authoring. V2 details controls are documented below.

Godot 4.6.3 controlled evidence: all 48 actual fresh profiles, 34 conventional
choices, exact v1 revision ID still valid, explicit upgrade preserves
ratings, revised name/left-handed batting and Forward overhand curveball
level 2 materialized by the same V7 pitch-style adapter. Rejected reserved exotic and invalid
duplicate, capacity, mastery and newline names.
JSON save/load and separate-process v1/v2 details reopen passed, no authored
resource or Career save modified.

The v2 details controls are now wired into the default roster screen.
Edit names, batting/throwing hand and switch hitting, choose the capacity,
add/remove/reorder actual conventional pitch IDs, and change selected
mastery. The revision browser includes name/repertoire-only edits; search
matches authored and draft names, and Revert restores all player fields.
The actual controlled editor probe changes the name, batting hand and
switch flag, replaces a pitch with the current Forward overhand curveball,
moves it to first position, sets mastery 2, saves, reverts and opens
the exact revision. It then mounts the real field with this edited
pitcher, launches the selected pitch via ordinary windup/release, returns
with the same draft and no Career save. Pinned Godot 4.6.3 passes the
compact minimum geometry and close protection checks. Native visual
and human-operated input remain unqualified.


Workspace saved and component revision pickers display concrete change
labels, a remaining-change count when useful, and a short fingerprint.
The full immutable ID remains the selection metadata and is revalidated
on open. The existing controlled Workspace probe now distinguishes two
same-count Workspace and two roster revisions, selects each exactly, and
reopens the original mixed document. This changes captions only; no
draft migration or new publication support.
