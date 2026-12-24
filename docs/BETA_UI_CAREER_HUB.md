# Career clubhouse: researched follow-on UI acceptance

Design and acceptance only. Implement after the progression gates and after
the first result → settlement → Shop slice in BETA_UI_FIRST_SLICE.md passes.
No gameplay, admission, save, titles, lineup, or asset changes are made here.

## Direction

Use the existing Wiffaltro ClubhouseTheme as the visual language: ink and
field green, paper scoreboard, small gold action accents, straightforward
baseball numerals. Balatro's official media is a reference for clear
payoff hierarchy; Rockstar's GTA VI official media is a reference for
cohesive setting and type hierarchy, not a model for its actual in-game
menus. Do not reproduce either visual identity.

References: [Balatro official media](https://store.steampowered.com/app/2379780/Balatro/),
[Rockstar GTA VI official media](https://www.rockstargames.com/VI/media/screenshots),
[Godot 4.6 Control layout](https://docs.godotengine.org/en/4.6/tutorials/ui/),
[Godot 4.6 multiple resolutions](https://docs.godotengine.org/en/4.6/tutorials/rendering/multiple_resolutions.html),
[Microsoft XAG 112 consistent navigation](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112),
[Microsoft XAG 102 contrast](https://learn.microsoft.com/en-gb/gaming/accessibility/xbox-accessibility-guidelines/102).
These are design and accessibility references, not claims of platform
certification.

## One genuine career, three visual states

The independently backed Common Doubleheader opening pair is the
acceptance fixture: 1,589 existing Club Credits, 42 paid Season Cash,
scores 5–0 and 6–8 in the managed fixtures with the four CPU results, and
next pair available. The signed first-to-return workload is verified;
do not assert next-pair recovery, later titles, or Mac performance.

1. **Career home / Continue.** Show league and difficulty, current season
   and pair/round, then the primary next action. Put current Season Cash
   and banked Club Credits side by side with distinct labels. Preserve all
   actual Continue, save verification and recovery callbacks. A genuine
   blocked or unverified save explains the state and offers the existing
   permitted recovery action; never disguise verification as gameplay or
   present new career as its replacement. Keep title locks factual:
   available, earned but not yet selected, or locked with the authored
   qualification. Do not show a prospective unlock as an earned badge.
2. **Doubleheader pair card.** Two adjacent scoreboard columns at normal
   width; stack them in chronological order at compact width. Label each
   game and its teams, managed or CPU, pending/saved/paid, and the real
   next action. Use the existing native order, not a reordered screen
   table. Show pitcher workload by player ID and separate a carry indicator
   from a game's pitch counter. No fabricated stamina forecast. Prices
   and payouts come from the same verified source; the cash receipt stays
   visible after reopening.
3. **Season close / next choice.** Keep the completed scoreboard and
   verified award visible above a compact row of truthful choices. An
   unbanked close is a distinct action from a banked one; draw no new
   celebration or title ribbon until the native receipt is committed.
   Cancel is the default focus for destructive/session-changing review.
   If a route is guarded by a disabled native feature, do not display
   it as available. Preserve all existing career/Shop/workshop/draft
   controls; this is a visual hierarchy pass, not a scope cut.

## Acceptance measurements

- Use the authored 1280×720 viewport and the smallest supported compact
  window (existing 700×400 qualification capture as a reference). Use
  containers with minimum size and sensible expansion to stack cards,
  not fixed coordinates for the main action or budget. Never hide actions,
  cost, receipt or required save status beneath a scroll cutoff.
- Existing palette relative-luminance contrast (sRGB flat swatches, not
  screenshot measurements): paper on surface 13.11:1, muted on surface
  8.13:1, gold on raised 7.27:1, green on raised 7.37:1, red on raised
  5.83:1, ink on gold 10.84:1; line on surface 2.23:1 and gold focus on
  gold fill 1:1. Keep the readable combinations and use explicit labels
  as well as color for paid/held/locked. Treat line as decoration, not the
  only state indication. Target at least 4.5:1 for ordinary text and 3:1
  for required control/focus boundaries, verifying against actual rendered
  backgrounds. Do not claim a contrast pass from swatches alone.
- Check input in the actual native window: mouse parked, keyboard and
  controller navigation through Continue, pair and shop choices, visible
  focus on and off the primary gold action, Cancel default on a real
  confirmation, predictable return to the preceding action. Do not add
  an invisible focus trap or alter action bindings for visual convenience.
- Verify one normal paid pair reopening and navigation without changing
  cash, credits, scores or original slots. Confirm one actual cancellation
  leaves the revision unchanged. Do not replay the completed pair merely
  for screenshots. The native menu captures, not headless source checks,
  establish the visual acceptance.

