# Reviewed exhibition build (first authoring release slice)

The Studio owner can edit one roster rating, play it in Studio, save and
reopen the draft, then use Workspace's source-review control to export the
self-contained review. This tool gives that reviewed revision a separate
exhibition build with a unique app title, bundle ID, save namespace and
visible before/after value. It must independently regenerate the reviewed
source, qualify the edited authored player and refuse a stale Workspace;
then it exports from that actual modified assembly and verifies the exact
packed resources and actual match entry/pitch controls. The original
checkout, installed game and Studio drafts stay unchanged.

The first supported build is deliberately one reviewed rating (Contact, Power, Fielding or Pitching; Pitching must materialize into both command and stamina). It does not
publish a production content version, enable Career, open the original game
save, install an update, or provide a general-purpose editor. Broader/mixed
reviews are refused; this is not a shortcut around the game's source pin
or version-specific save validation. Identity and other Studio drafts
remain available in Studio but are not supported by this preview builder.

Developer bridge (the owner does not need to install Godot or run commands):
take an exported reviewed JSON from the owner, retain it privately, and run
`build_review_preview.py --review <review.json> --output <new-directory>`
with the pinned editor and, for Mac, official pinned export templates.
The tool independently recompiles the review against clean checked-out
source before building. If the review is stale or unsupported, keep the
owner's old draft/build and explain the refusal. Delivery of the separate
app requires the applicable private-transfer authorization. Close this
reviewed exhibition and reopen the unchanged earlier game or Studio to
return to the old authored content; do not replace either installed app.

The Mac workflow uses ONLY a synthetic review created through the real
exported Studio controls; it never uploads any app, draft, save, rendered
capture or raw evidence. It verifies the edited player in the separate
exported exhibition and reopens the original immutable Studio pack, with
the exact saved draft still present. Owner-operated remote/local build
automation, production publishing and a usable production-content rollback
remain distinct future steps; the preview is not that finished handoff.
