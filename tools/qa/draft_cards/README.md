# Starter draft card layout

The installed successor menu now presents actual draft offers in a responsive
grid, with picked roster progress, each player's B/T, all four effective
ratings and actual repertoire grouped with that player's original named
draft button. The legacy/private menu, offered IDs/order, Workshop/history
links and ownership/save admission remain unchanged. The existing
app.draft callback is still guarded by the render token, owner, session
and saved bytes. A pick is still immediate and saves through the same
normal path; the interface says so.

Copy probe.gd and probe.tscn into a fresh Forward assembled project under
res://draft_cards_qa/; use a disposable HOME/XDG profile and pinned Godot
4.6.3. The test creates an actual detached Standard Base draft, evaluates
the real menu at 1280×720 and 700×400, verifies 3/2 columns/no overflow,
every offered ID/order, four actual rating values and pitch IDs, focus,
exact selected ID callback and stale render refusal. One real detached
model pick updates progress and removes that offer; no installed write
is made. Unchanged gameplay fingerprint and all checks passed. This is
headless geometry/data and callback evidence, not rendered visual or
user-operated sign-off or a native owner save test.

Physical-window regression: the shipped canvas-items scale keeps a full
logical canvas even when the native window is compact. Use the narrower
of logical grid and actual Window width, and observe Window resize as
well as Control resize. The controlled probe keeps logical grid width
1232 while changing its Window to 700×400, and verifies two columns;
the normal and compact layout/model/callback tests remain required.
See Godot 4.6 multiple resolutions and Window content scaling:
https://docs.godotengine.org/en/4.6/tutorials/rendering/multiple_resolutions.html

Owner-directed visual refinement: the exact player name action receives a
native sports credential banner, the same masthead face and stronger
left-aligned text, and the actual four ratings now use compact 0–10 grade
strips plus exact numeric cells. Neither offers, rating values, repertoire
nor guarded draft callbacks change. Controlled real Forward draft test
passed normal/compact geometry, four exact rating bars and values per
card, exact choice/stale-action guard, unchanged fingerprint, no save.
No claim about rendered Mac pixels or character design.
