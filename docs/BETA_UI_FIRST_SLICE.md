# First UI pass: the Scramble clubhouse

This is a design and acceptance brief, not an implemented visual pass. Start
the pass after the progression gates. Keep the existing gameplay, content,
input map, installed save controls, and original development views intact.

## Take the principle, not the look

- [Balatro, official media from LocalThunk and Playstack](https://store.steampowered.com/app/2379780/Balatro/):
  a result is a payoff, not a log. Its score and action are the first things
  you notice. Wiffaltro can do that with a box score and a cash receipt
  instead of copying its cards, type or effects.
- [Rockstar, GTA VI promotional screenshots and artwork](https://www.rockstargames.com/VI/media/screenshots):
  the setting has a distinct visual voice. This is a reference for art
  direction, not evidence about its in-game menus. Use our own ballpark
  language: painted scoreboard numbers, a cream scorecard, deep field green
  and a small gold accent. Keep texture and motion away from essential copy.
- [Godot 4.6 Control navigation](https://docs.godotengine.org/en/4.6/classes/class_control.html)
  and [Button focus](https://docs.godotengine.org/en/4.6/classes/class_button.html):
  use the existing theme and explicit navigation where automatic neighbors
  would wrap wrong. Do not rebuild the input system for this slice.

## One path, three screens

Use the verified Scramble 24–23 result as a visual fixture. The first
playthrough is **result → settle → shop**. That fixture does not establish
earned progression; use the already-approved exact settlement separately.

1. **Result.** A scorecard anchored by named Away and Home columns, strong
   numerals, result and round name. Lead with “Game saved · payout pending”
   while unpaid. Keep the actionable Continue/Settle label prominent; don't
   animate the cash balance or play a payout sound yet.
2. **Settled.** Show the persisted receipt and the updated balance together.
   The known +18 result is a concrete reference for the amount hierarchy.
   Celebrate only the new verified receipt, with one quick original cue
   respecting saved mute. Returning to this screen or reopening the save
   never replays the payout animation or sound.
3. **Shop.** Keep the current budget in the same visual position. Give each
   offer a clear name, cost and one readable effect. Compare currently
   equipped vs proposed in the review, including net cost, removed effect
   and what is inactive. Scrolling may hide the card list, never price,
   balance, or the decision buttons at the bottom of the review.

Use the existing Scramble result and settlement callbacks in the installed
Career menu, Shop’s existing quote/review and `ClubhouseTheme` components.
Do not change progression, conditionals, payouts, resource history, or
button methods to make the visual example work.

## Pass once before scaling the style

- Capture the three screens along one genuine interaction at the normal
  window and check the smallest supported window for clipped effects.
- Park the mouse. Navigate to and off the gold primary action using keyboard
  and controller. If the focus outline merges into the gold fill, use
  existing dark ink on that primary only; keep gold focus on dark controls.
  Check the result and comparison review so the visible focus follows the action.
- Confirm the same balances and Pay/Continue actions after the visual
  change. Open the settled round again: readable receipt, no renewed cue.
  Verify that viewing a different offer or canceling the review does not spend Cash.
- Keep routine UX and HUD edges separate from the main slice. No pitch, game
  camera, character retuning, original art replacement, or release-ready
  screenshot claims from headless output.
