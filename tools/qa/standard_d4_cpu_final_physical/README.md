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
