# Native Mac Career acceptance

The Linux preflight verifies the package, not a playable Mac app. Use an
exact, independently verified recovery-branch checkout and its matching
preflight output (same revision, tree and parent). The project has a separate
Mac Career test save directory. Use a fresh disposable macOS account and do
not move an existing player save into it.

1. On a Mac with Xcode Command Line Tools and the matching official Godot
   4.6.3 editor, add the Universal native bridge to a **new** copy of the
   audited package. The local signing flag is optional, ad-hoc, and intended
   only for this disposable native QA. It makes no Gatekeeper setting
   changes and does not notarize the app.

   ```sh
   python3 -B tools/stage_successor_career_macos.py \
     --godot /absolute/path/to/Godot.app/Contents/MacOS/Godot \
     --preflight /absolute/path/to/audited-preflight \
     --output /absolute/path/to/new-native-qa-output --adhoc-local-qa
   ```

2. Open the new app from Finder. Confirm the real Career menu uses the
   isolated `WiffaltroCareerMac-v1` location. Start one real draft and
   managed game; Save, finish the normal CPU fixtures, then settle once.
   Record the actual scores and once-only Cash reward. From a fresh Finder
   process, use Continue and check the same scores and balance.
3. While the isolated owner is open, a second process must not acquire
   the same save lease. Before running another round, verify closing the
   owner also stops an in-flight read-only worker and a fresh normal launch
   can regain the lease.
4. On a **copy** of this generated test profile only, check the normal
   interrupted-save recovery prompt and Cancel first. Confirm preserves
   both committed revisions; reacquire the save after one full launch.
   Do not use a prior-version personal save as test input.
5. This native smoke test does not prove every progression route, rendered
   focus/camera acceptance, or a distributable beta. Run the planned visual
   pass after progression gates; distribution separately needs authorized
   Developer ID signing, notarization, and a normal Gatekeeper launch.
   Do not alter platform security settings to make a failing launch pass.

Primary reference: [Apple Code Signing Tasks](https://developer.apple.com/library/archive/documentation/Security/Conceptual/CodeSigningGuide/Procedures/Procedures.html)
and [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
