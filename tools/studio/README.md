# Studio S0 (foundation, not a graphical application yet)

`python3 -B tools/studio/assemble_studio.py /tmp/new-wiffaltro-studio` creates
a **new** project, using the same source assembly and Forward overlay as
the game. It copies no profile, cache or save. The Studio entry point is
currently the controlled roster probe only. The application name and custom
user-data namespace are distinct from the playable Career.

Use the verified Godot 4.6.3 editor binary, a fresh HOME and XDG data, config
and cache directories. Import the assembled project, run
`res://studio/roster_probe.tscn`, then a second process with
`-- --reopen <STUDIO_REVISION hash>`. Do not point Godot or this assembler
at a real player's save directory. S0 stores only content-addressed draft
JSON in its own project namespace. No installed Career save or authored
Resource is written, and no changes are activated in production.

The draft schema binds the roster projection and existing authored table
signature, not a full game/replay identity. Integer normalization is explicit
after JSON decode. Pending write files are not valid revisions. The current
storage assumes a single active Studio process; a multi-process workbench
will require separate ownership control before distribution. The next stage
adds the actual graphical roster UI, preview launch and human-usable revision
browser.
