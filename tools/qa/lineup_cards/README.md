# Starter pregame lineup layout

Four responsive player cards show batting order, hands, opening defensive
role, effective match ratings and actual repertoire alongside the existing
player inspection and up/down controls. Pitcher/fielder selectors and
Play Game / Season Hub footer remain the same ticketed actions, and paid
sponsor hints remain in scope. The private/legacy table is unchanged.
No roster, lineup eligibility, choices, admission or persistence rules
are changed.

Mount probe.gd/tscn at res://lineup_cards_qa/ in a disposable Forward
assembled project; pinned Godot 4.6.3. The controlled probe drafts an actual
four-player model, verifies effective ratings, pitch IDs/order and existing
inspection/swap metadata, no horizontal overflow at 1280×720 and 700×400,
visible Play footer, distinct current pitcher/fielder, exact swap/role/Play
tickets and stale render refusal. No installed save writer, rendering,
physical input or entitlement is claimed. Gameplay fingerprint unchanged.

## Normal-window matchday board

The actual first screenshot showed the second row of batting cards and
defensive assignments below the scroll fold in a 1280×720 window.
The new layout uses four equal-width numbered player cards at the normal
window and preserves two cards per row at 700×400; opening pitcher and
fielder sit together in a separate responsive panel. Focus, inspector,
exact ratings and repertoire, reorder tickets, and Play / Season Hub
remain intact. The controlled Forward probe passed the four/two-column
geometry, all four cards and both assignments enclosed by the normal
scroll viewport, and all prior callback guards with zero failures.
This is a layout/guard check, not native rendering sign-off. The native
UI driver additionally requires the full unscrolled matchday board and
actual viewport captures without playing a round.
