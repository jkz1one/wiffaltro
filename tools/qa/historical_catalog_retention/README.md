# Historical catalog replay diagnostic

This is a read-only QA technique, not a released save reader or a proof
substitute. Godot's resource cache is reference-counted; see [Resource](https://docs.godotengine.org/en/4.6/classes/class_resource.html)
and [ResourceLoader](https://docs.godotengine.org/en/4.6/classes/class_resourceloader.html).
The historical V7 provider loads each authored exotic and returns a detached
copy, and the V5 provider repeatedly loads the authored manifest. Keep the
authored reference alive without modifying the source, dependencies, file
paths, or returning the authored resource to gameplay. The historical
archived signature remains unchanged; changing the V7 provider source itself
would change the signature, so do not edit it just to cache recipes.

Apply the exact tested QA-only patch in a disposable historical QA project
to the original read-only qualification scene before rebuilding.
Keep all original replay and checksum checks. The QA scene must fail closed
if references or detachment checks fail. Do not alter a historical archive
or mark any title earned merely because resource retention succeeded.

Measured diagnostic observations (original historical source and archive
unchanged, all bounded runs stopped without a strict origin pass):

- 90-second baseline verbose run: strict six-page replay entered, 201,533
  total log lines; the four exotic pitch assets loaded 20,977 times combined.
- 180-second four-reference variant: matching authored rules signature and
  detached recipe/delivery checks passed; each exotic asset loaded once.
  The older manifest still loaded 14,104 times.
- 300-second 12-reference variant: matching signature, strict six-page
  replay entered, only 150 total verbose log lines. Replay still timed out;
  eliminating resource loads is not proof the historical archive was fully
  verified, or that the current installed build can admit its title.

This identifies a real source of wasted I/O during development testing.
Do not repeat the same full archive check without a materially new reason.
The patch is QA-only; independent actual gameplay and save/restore parity
are required before a production retention change. This does not establish
ordinary Continue, Mac performance, visual play, or installed Dynasty entry.
