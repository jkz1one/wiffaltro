# Standard Base: exact old rules, current-menu QA

The normal recovery build still refuses the older Standard gameplay catalog
without modifying either save slot. This separate, disposable Linux probe
asks whether the current menu can restore and reach control using the exact
older Standard rule source. It is not an upgrade, a compatibility grant, or
a release build.

1. Use the independently backed synthetic CP1080 profile. Pin both slots
   against its custody record before starting; never use an original profile.
2. Assemble the pinned recovery build at `1d0b253c29864a1481d46a404ff58931b3fe5ddc`.
   In a disposable QA export only, replace
   `src/gameplay/season/successor_league_general_v2/physical_context.gd` with
   the exact source at `eb765c700a27c3a2df665d1486f84f2298740c17`. Match its
   SHA-256 to the same resource in the exact old pack. The Standard
   empty-rule branch is unchanged; the combined resource also differs in
   Doubleheader admission, so do not use the older file in stock builds.
3. Use `legacy_control_driver.gd.txt` only as the QA bootstrap’s launch body
   and retain native owner/worker routing. Export headless Linux QA. The
   compared recovery QA packs must differ only at the bootstrap entry and
   the stated physical-context resource.
4. Run in a new private `/tmp/wiffaltro-standard-proof.*` data root.
   `LEGACY_QA_CONTINUE_TO_CONTROL` means the normal Continue recovered three
   exact completed scores, two physical reports and 6 Season Cash, and
   the normal Play Next Game action reached control at fixture 3 without
   changing either slot. Stop without completing or saving that match.
   Keep the test overlay and any saves out of the shipped build.

This narrows the incompatibility to rule identity for this one fixture.
It does not enable a legacy reader in normal Continue, rewrite old reports,
authorize a migration, qualify another gameplay build, or certify macOS.
