# CPU-only event simulation candidate

January 1, 2027: Owner direction is to eliminate player waits for invisible
computer games. Preserve the existing actual player-controlled physical game,
authored content, standings, payouts and old saves. CPU-only games must be
fast, not full 3D scene replays with a longer timeout.

## Established references (design references, not copied code)

- [ZenGM Baseball](https://zengm.com/baseball/) and its
  [playable browser game](https://baseball.zengm.com/): a disposable local
  league dashboard was created and its standings, schedule, batting order,
  pitching, game logs, ratings and stats navigation inspected. The modern
  source is not open source. Its [legacy repository](https://github.com/zengm-games/zengm-legacy)
  explicitly licenses original code Apache-2.0; bundled dependencies are
  distinct. Use its separation of game simulation and presentation as a model.
- [OOTP simulation module](https://manuals.ootpdevelopments.com/index.php?man=ootp24&page=simulation_module)
  demonstrates quick statistically simulated matchups, park factors, rest,
  player statistics and box scores, separate from play-by-play mode.
- [MIT Baseball Simulator](https://github.com/mbutler/baseball-simulator)
  demonstrates batter/pitcher event probabilities, fielding, baserunning and
  pitcher fatigue. Its third-party MLB data is not reused or redistributed.
- [Bukiet, Harold, Palacios, A Markov Chain Approach to Baseball](https://digitalcommons.njit.edu/fac_pubs/16871/)
  establishes the base/out state transition approach, including distinct
  batting orders, pitching and defense. Wiffaltro's existing inning,
  bases/outs and match record state are already suitable for that approach.

No outside code, images, rosters or statistical data were copied. The
candidate uses native project classes and our own provisional coefficients.
The old source had a quick team-strength Poisson final score, but that loses
the player-level events needed by the current career. Do not resurrect it,
or label statistical evidence as a physical match report.

## Candidate boundary and follow-up

This is an isolated implementation under QA, not a playable release switch.
It captures a fresh detached MatchState and refuses team 0 (managed fixtures).
It uses existing PitchingStrategy, authored repertoires/mastery, fatigue,
league state, pitch costs, gear/sponsor workload, handedness and relief
behavior, authored park dimensions, and the existing MatchState/base/out/
mercy/extra inning/score/performance methods. No scene or physics ticks are
required; the generated result has a distinct versioned kind and records
each pitch, player workload, play outcomes and final score. The result is
not a physical witness and cannot settle any production season yet.

Next: benchmark actual current nonplayer fixture projections (regular,
playoffs, all league modifiers relevant to NPCs); calibrate probabilities
against already available genuine physical-replay aggregate results rather
than rerunning seasons; incorporate remaining tactical/sponsor/gear and
venue factors and pitcher workload carry. Define a deterministic, versioned
request/receipt and replay it from the exact pregame roster and fixture
before accepting it. Mixed historical physical reports and new statistical
receipts must keep their own validators; never rewrite old reports, relax
managed-game proof, grant a reward from fixture headers or fake a physical
witness. Connect the shared settlement and once-only save writer, then
measure actual round click-to-paid, playoff close and cold reopen in a
disposable installed Career. The player should be able to advance after a
short wait measured in seconds, not several minutes.

Run: copy all three .txt files without the suffix into
`fast_npc_event_sim/` inside the isolated current Forward source project,
run `godot --headless --path <project> res://fast_npc_event_sim/probe.tscn`
with a fresh isolated HOME/XDG. The native test constructs four actual
authored players per side, verifies deterministic seeded events, no source
mutation, exact pitch counts/workload and managed-input refusal, then runs
32 additional distinct seeds. This is not a paid installed Career.

Native Godot 4.6.3 Linux controlled result: exit 0, 57 checks, zero
failures. One complete game 2–3 in 18.410 ms after scene startup; 32
additional games in 977.026 ms, 26 different scores, 337 total runs and
4,765 pitch events. This is the detached event engine wall time (including
fresh snapshot but not launching Godot or installed Career settlement),
not a measured player wait or a balance claim.
