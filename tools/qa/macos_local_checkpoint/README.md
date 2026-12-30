# Mac authenticated checkpoint transport

The prior shared local checkpoint binding assumed the Linux executable's
adjacent PCK and the separate Linux launcher. In a signed Mac app the PCK
is in Contents/Resources and the native lease bridge in
Contents/Frameworks. The shared local proof transport now binds the exact
Mac executable, actual PCK and bridge hashes, the same profile-root hash,
exact canonical body, ordered page inventory, and image hash. It accepts
only an already-admitted Mac owner or fixed read-only worker. It uses a
distinct Mac domain; Linux package paths and binding bytes are unchanged.
The required-page inventory checks all filenames against their contents,
and retains the existing bounds, interruption, file and symlink checks.

This is shared transport, not a title verifier, new admission route, save
migration or portable cache format. Existing writer-current checks,
typed recapture, original canonical slot/history, strict reader fallback
and gameplay fingerprints are untouched. Other deliberately Linux-only
route/ancestry guards remain unchanged until qualified. An unavailable
or invalid local proof still means a strict cache miss.

The isolated native QA workflow starts the actual signed app twice under
its genuine native lease. It uses two tiny synthetic non-Career page
members and a separate QA key/cache domain. Phase 1 verifies exact
executable/PCK/bridge identity, strict inventory and stale-write refusal,
then publishes a synthetic transport image. Phase 2 requires a cold
read of the exact image, missing/changed page, body/order/domain,
non-private mode and modified-image refusals; removes the exact test
files; and requires no canonical Career slot. It never invokes any
production title or save writer and uploads no data. Native transport
timing is not a measured later-career Continue time.

Local controlled assembly and Godot script-load check passed, including
unpackaged refusal. Actual native two-process qualification is separate.

Native Intel run 52845967359 (job 163591246944) on `521b271`:
executed MAC_QA_CHECKPOINT_CREATED exact_bundle=true lease=true
no_career_slot=true, followed by MAC_QA_CHECKPOINT_COLD_PASS
exact_bundle=true missing_and_changed_pages_refused=true
body_order_domain_mode_and_image_refused=true no_career_slot=true
transport_ms=904. Both native phases passed; synthetic files removed.
No actual higher-league Career was opened or measured.
