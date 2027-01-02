# Standard D4 CPU-only Grand III final

This probe uses the actual authored season fixture, exact Grand III public
snapshot and normal physical match automation. The 32 previous score headers
and 22 prior CPU score headers are controlled detached inputs; they are not
verified paid games, a Career save, or an earned entitlement. The probe does
not write or consume an installed slot or award Season Cash/Club Credits.

Use a freshly assembled Forward owner source project with the exact
authored project.godot (SHA-256
9650ccc2ce6957eda9f088663597bd754098dc05d42d0a00c9fa25c7085e35fd).
Do not reuse the modified packaging bootstrap configuration. The untouched
reviewed file profile must qualify first. Copy the two probe files without
the .txt suffix to d4_grandiii_controlled/ at that isolated project root.
Use Godot 4.6.3 and a fresh private home:

    T=$(mktemp -d /tmp/wiffaltro-d4-grandiii-controlled.XXXXXX)
    mkdir "$T"/{home,config,data,cache}
    HOME="$T/home" XDG_CONFIG_HOME="$T/config" XDG_DATA_HOME="$T/data" \
      XDG_CACHE_HOME="$T/cache" WIFFALTRO_ISOLATED_TEST=1 \
      WIFFALTRO_DYNASTY_ENGINEERING=1 godot --headless --fixed-fps 60 \
      --audio-driver Dummy --path "$PROJECT" res://d4_grandiii_controlled/probe.tscn

A valid run prints D4_DIAG then D4_GRAND_III_CONTROLLED_PHYSICAL_START
when the exact field is physically mounted. That proves recognition and
startup only. A completed game must separately emit
D4_GRAND_III_CONTROLLED_PHYSICAL_PASS, with native report validation,
a non-tied final, exact fixture identity and unchanged detached input
and absent installed slot. A timeout or refusal is not a passing game.
Neither result proves actual installed paid close, retry, or Dynasty entry.

## January 1, 2027 result

On the reviewed Forward Linux source assembly, the original router refused
the otherwise exact authored Grand III fixture. With the narrow router
change, the native stadium mounted and the CPU-only final started. The
600-second end-to-end test timed out before the final report; the physical
completion, settlement and installed Career remain open. A previous
isolated packaging-source attempt failed the startup source check because
its configuration had been modified by export; restoring the unchanged
authored configuration passed all 1,246 exact source pins. This was a
test-harness correction, not a change to runtime acceptance.

## Bounded startup and physics attribution

The timing probe is an observation-only variant of the controlled final. Copy
timing_probe.gd.txt and timing_probe.tscn.txt as probe.gd and probe.tscn into
d4_grandiii_timing/ in the isolated source project. Use the same fresh profile,
add a private existing output directory under that profile and set
WIFFALTRO_GRAND_III_PROFILE to its absolute path. It uses the original
passive attribution collector, no altered gameplay or acceptance.
It reports progress every 30 physics frames, terminates after 240, and
writes local stage summaries; it does not complete or settle a match.

On the January 1 baseline, mounting (after job preparation) took 130.64 s,
with 106.25 s attributed to nine geometry comparisons. The first 240
headless fixed-fps frames completed in 21.46 s with four releases,
two plate appearances and no interruption. The 1,467 repeated lighting/
environment checks took 10.67 s; the separate public context checks took
4.61 s. This is a bounded instrumented diagnostic, not a complete game or
player-machine framerate measurement.

For the cold geometry equivalence test, copy geometry_compare.gd.txt and
geometry_compare.tscn.txt into grandiii_geometry_compare/ as probe.gd and
probe.tscn. Use a disposable profile with the prefix
/tmp/wiffaltro-grandiii-geometry. and the same exact stock source configuration.
It compares the full native geometry bytes on two fresh authored constructions
using reflection and the existing per-comparison property-name scratch;
changing the geometry transform must be visible to both versions.
Baseline Godot 4.6.3 produced 52,996,204 identical bytes, 17,699 ms reflection,
4,057 ms with scratch, and passed the mutation test. The scratch stores only
property names; every property value, object guard and byte comparison stays fresh.

The matched new-source controlled sample passed: mount 68.433 s versus
130.639 s following job preparation, nine comparisons 42.623 s versus
106.245 s. Post-mount 240 frames were 22.349 s versus 21.464 s, both
with four releases and second plate appearance, no interruption.
The reduced startup cost is verified; the full match remains unqualified.

## Grand III headless-only presentation qualification

The unchanged physical callbacks already validate the issued property each
physics frame and at pitch, fielder and ball-contact boundaries. The existing
headless worker restores/freezes its cutaway. The candidate skips only
unseen receiver/actor presentation refresh for the exact issued, neutral,
nonplayer Standard D4 Grand III final. The same bound match is rebound,
never changed. Force-visible, presented, unfrozen, different fixture or owner
and unissued paths keep the original code. All source, actual geometry,
physics, collision, callback, full match and report checks remain.

Native bounded sample: 240 physics frames 22.349 → 9.185 s, with the same
four pitch releases and second plate appearance, no interruption. The 239
actual property physics callbacks remained, as did distinct pitch, fielder
and ball-contact checks; full callback count 1,467 → 481. The scope probe
passed eligible headless, force-visible refusal, presented refusal, unfrozen
refusal and actual physical callback integrity after restoring the flags.
The previous unoptimized full probe passed 540 s after mount and was still
in inning 3; this exceeds the production parent timeout even before startup.

Copy headless_full_probe.gd.txt and headless_full_probe.tscn.txt as probe.gd
and probe.tscn into d4_grandiii_headless_full/ in the exact source assembly.
Use the same fresh isolated profile, no passive profiler, and the same
headless fixed physics command as above. It executes scope controls before
the actual full final, prints progress every 240 frames, and requires the
unchanged actual native report plus exact final binding to pass. No installed
Career slot or entitlement is written. Full controlled result still pending
at this checkpoint.

## Accepted full native result through separate pregame adjudication

Use the superseding adjudication_probe.gd.txt and adjudication_probe.tscn.txt
as probe.gd and probe.tscn under d4_grandiii_adjudication/ in the exact source
project. The earlier headless_full probe is retained as historical evidence:
it completed five innings with native report validation and non-tied score,
then incorrectly passed its mutated worker roster to the parent result
reducer. The real parent prepares a fresh pregame job. The corrected probe
derives an independent job with exactly the same binding and fixture before
the match, verifies that its pregame roster remains unchanged, and tests
native report, choice/tactical and initial-workload predicates before calling
the actual result reducer. It does not weaken or modify production logic.

January 1, 2027, native Godot 4.6.3 Linux: exit 0.
The controlled actual neutral Grand III final (fixture 32, Away 4 at Home 3)
finished 7–3 with 136 pitch releases. The matched native report, tactical and
choice evidence, initial workload and unchanged pregame roster all passed.
Physical report capture completed at 371.538s after mount; actual fresh
result acceptance completed at 375.159s after mount (not click-to-payout).
No installed Career slot, prior earned title, paid season-close receipt or
next-season save was created. Prior score headers remain controlled.

Both earlier full baseline and optimized runs also produced matching inning,
half, plate appearance, release count and interruption status at all 41
sampled frame checkpoints 0–9600. Their final sampled post-mount times were
866.709s versus 303.346s; the runs overlapped for part of their execution,
so compare observed samples rather than asserting physical-machine speed.
The baseline exceeded the actual 540s parent worker deadline even before
startup. Current installed parent total time, paid close, fresh reopening
and same-tier/Dynasty continuation still require an exact earned source.
