# Dynasty Workshop stored-copy quote and receipt

The detached quote uses the existing construction catalog, initial stock,
purchase journal, and completed Dynasty receipts. The detached flag receipt
replays the original close, price and previous copies before it can be read. It does not make a new
item purchasable in the Career menu or enable a placement family. Existing
chair, cone and sign purchase/save shapes are untouched.

In a disposable project assembled with `tools/assemble_successor.py
--dynasty-owner --preserve-authored-project`, attach `probe.gd.txt` (copied
as a `.gd`) to a plain Node scene. Run that scene with Godot 4.6.3 headlessly
after import. Set `WIFFALTRO_ISOLATED_TEST=1` and use new HOME and XDG
directories under a folder named `workshop-stored-receipt`. The probe
must print `WORKSHOP_STORED_RECEIPT_PASS synthetic history only` and exit zero.

The standalone test creates score vectors in memory, not a played dynasty.
It checks the authored flag's earned gate and current copy price, invalid
receipts, existing sign quote parity, balance after prior purchases, and
continued rejection by the older sign-only route. It also validates one
new detached flag copy, debit, stale and duplicate rejections, and exact
replay at the original close after a later season. No player
profile, active season, or save file is needed or modified.
