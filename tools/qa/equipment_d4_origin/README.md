# Equipment D4: immutable D1 origin proof

An exact D4 cold read previously replayed the Equipment D1 title when no
optional local origin record existed. It discarded the verified origin from
that read. The D4 worker now offers the same bounded origin proof as D2/D3.
The parent publishes it only after the exact save and ordered archive pins
are still current and D4 adoption succeeds. The existing package- and
profile-bound record and its fallback rules are unchanged. The first
strict read, the intervening D2 and D3 closes, each D4 rollover, and the
current D4 state still have to pass their usual checks. No save format,
title, award, or durability boundary changes.

In an isolated Linux QA export, use `frame_driver.gd.txt` as the bootstrap
launch body and keep the native owner and worker checks. Use a new private
`/tmp/wiffaltro-d4-origin-proof.*` data root, without save files. A pass
checks a D4 response both with and without the optional origin wire,
the frame size limit, wrong nonce/page/revision/operation, failed worker
exit, empty and over-limit origin fields, and refusal outside a qualified
worker. It must not create a career save. These are transport and boundary
tests, not a title, full D4 restore, player-facing latency, or Mac proof.

Before timing claims, use an independently verified synthetic D4 save
with its exact ordered archives. Compare the first strict Continue, the
repeat on the same build, and a damaged optional record fallback. Check
both slots and every needed archived page for exact preservation. Do not
test against an original player profile or include private proof files.
