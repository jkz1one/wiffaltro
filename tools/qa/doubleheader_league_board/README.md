# Around the League: verified Doubleheader results and standings

The compact D2–D4 regular menu now shows named results for the current
round and the standings from fully paid rounds. It labels saved but
unpaid results separately and never alters the wallet, title, historical
scores or standings source. All earlier paid scores remain visible;
next-game/Finish Round controls precede the board. The board is a pure
projection of the already admitted regular journal/receipt, uses the
authored fixture mapping and original standings rank comparator, and
refuses a missing paid prefix or malformed fixture. The normal Career
standings remain unchanged. No new on-disk format or simulation rule.

`native_entry.gd.txt` is the exact QA-only bootstrap requiring the
existing Forward Doubleheader native lease, isolated generated data root,
marker and the previously backed exact synthetic D2 held-2 witness.
It compares three saved results (no payment), both paid transport
representations, and the original native standings ordering/runs for
all clubs, and refuses a wrong fixture or incomplete paid prefix. No game
is replayed or written. `menu_probe.gd.txt`/`.tscn.txt` exercise the
actual Menu/Clubhouse card in an isolated source scene using the named
results from that controlled proof; it verifies separate unpaid/paid
states, six standings rows and no saves. These are native/controlled
presentation tests, not an earned installed upper-tier season.
