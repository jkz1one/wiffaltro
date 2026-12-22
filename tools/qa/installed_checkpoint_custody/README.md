# Capture a generated installed Career checkpoint

Use this immediately after a verified two-slot **synthetic** Career milestone,
before moving to the next round or changing the package. This lane accepts
only the forward installed wrapper with an explicit ordered `head.pages` list. It pairs with
`tools/verify_successor_qa_bundle.py`; neither tool grants game admission.

1. Run the game in the disposable private `/tmp/wiffaltro-qa-data-*` profile.
   Close it after verifying the milestone. Record the independently observed
   primary, backup and ordered required page digests, plus the verified source
   revision and matching gameplay build. Do not use original player files,
   inaccessible evidence, or substitute a different prior page.
2. Run `python3 -B tools/capture_successor_qa_bundle.py <root> <root/new.zip>
   --synthetic-test-only --commit <source> --head-sha256 <head>
   --backup-sha256 <backup> --page <first-page-digest>`. Repeat `--page` in
   order for each dependency. This is explicitly the two-slot case; a
   one-slot draft must use its already approved separate fixture process.
3. The tool reads only the nominated members, checks exact pins and basic
   privacy boundaries, and sends the new archive through the existing reader
   before exposing its path without overwrite. Basic scanning is not a
   substitute for provenance or privacy review. Keep raw archives out of Git.
4. Audit and back up the generated archive privately, and verify the remote
   size, hash, destination and permissions. Keep those exact pins with the
   milestone. Use the matching package and the existing fresh isolated-profile
   reader to resume later. Do not replay complete rounds to replace a backup.
