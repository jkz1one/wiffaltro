# Dynasty Workshop stored-copy quotes

The detached quote uses the existing construction catalog, initial stock,
purchase journal, and completed Dynasty receipts. It does not make a new
item purchasable in the Career menu or enable a placement family. Existing
chair, cone and sign purchase/save shapes are untouched.

In a disposable project assembled with `tools/assemble_successor.py
--dynasty-owner --preserve-authored-project`, attach `probe.gd.txt` (copied
as a `.gd`) to a plain Node scene. Run that scene with Godot 4.6.3 headlessly
after import. Set `WIFFALTRO_ISOLATED_TEST=1` and use new HOME and XDG
directories under a folder named `workshop-catalog-preview`. The probe
must print `CATALOG_PREVIEW_PASS synthetic history only` and exit zero.

The standalone test creates score vectors in memory, not a played dynasty.
It checks the authored flag's earned gate and current copy price, invalid
receipts, existing sign quote parity, balance after prior purchases, and
continued rejection by the actual non-sign purchase route. No player
profile, active season, or save file is needed or modified.
