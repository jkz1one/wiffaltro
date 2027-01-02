# Doubleheader verified paid-prefix reuse

The native Doubleheader forward path previously replayed all paid rounds
to open the next game and could lose an already validated paid prefix
when the first CPU receipt replaced the bound revision. The existing
materialized-session fork is now retained only after a successful native
write. Its exact current body, head, archive pin, and preceding slot
hash are checked on use. The retained session is isolated from managed
match mutations; the last paid fixture and its two exact reports must
match before the next native match is materialized. A miss uses the
original strict reader; no on-disk format, title, reward, player rating,
or opponent progression changed. Playoff paths are unchanged.

The exact QA-only bootstrap `native_entry.gd.txt` runs under the existing
native Forward Doubleheader compatibility launcher, never a production
bootstrap. It requires Linux, the native lease, an isolated generated
QA data root, the synthetic marker and the separately backed exact D2
held-2 witness. It performs a full native detached settlement of those
previously generated reports and compares production retained-opening
against independent native next-field construction from the same verified
paid state. Invalid preceding fixture or changed report is refused, all
paid player/opponent build ledgers and individual stamina/debt remain
identical. No original save is opened, no synthetic title installed, and
no raw witness belongs in Git. Keep exact synthetic evidence private.

Prior exact native diagnostic: retained fork opened the next real fixture
in 3.219s; independent full strict native replay of the same paid evidence
65.244s. Both matched the actual request, full ledgers, debt and stamina.
The actual current production helper then passed the native reviewed
3135-source mount and exact fixture comparison in 5.511s, including
wrong preceding round/altered report refusals. This isolates detached
match preparation, not genuine installed player click time or Mac latency.
