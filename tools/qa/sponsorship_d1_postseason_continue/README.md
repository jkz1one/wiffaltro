# Sponsorship D1 settled postseason: Continue

Use an isolated installed Linux Forward qualification profile with an
authored Sponsorship D1 retry that finished the postseason. Keep the exact
two slot revisions and all immutable pages unchanged. No fixture or test
output is part of this source checkpoint.

1. Activate the normal Continue action with no local marker. It still runs
   the fixed strict reader before it can write a local marker.
2. Quit and repeat Continue. The current season is restored canonically;
   only the strict verification of unchanged history may be reused.
3. Corrupt just the optional marker in the isolated profile. Continue must
   fall back to strict verification, preserve the paid state, and repair
   the marker.
4. With the restored marker in place, temporarily remove an older required
   page from the isolated profile, leaving the newest page and both slots
   intact. Continue must refuse without modifying the remaining data.
   Restore the exact isolated page at the end.

The tested ordinal-five paid semifinal-loss save held 33 scores and 134
Season Cash. On the same Linux headless qualification setup, normal repeat
Continue was 72.961 s before and 13.817 s with the candidate. First strict
was 85.484 s; damaged-marker strict fallback was 81.847 s. The required
older-page test refused. No original save, league rules, title eligibility,
or save format changed. This does not qualify macOS or the earned D2 path.
