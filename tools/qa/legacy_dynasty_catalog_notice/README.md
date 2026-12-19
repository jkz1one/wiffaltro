# Historical Dynasty gameplay-version notice

Strict Continue still rejects saves with incompatible gameplay rules.
For a known Dynasty v2 session inside a common V4 save, an old gameplay
catalog with the same player catalog now gets a specific read-only
notice to try the original build. The reader does not alter either slot
or treat catalog metadata as proof that the rest of the save is valid.

Test with a disposable exact copy of a historically valid Dynasty
Workshop save. Confirm that the gameplay identity is different, the
player identity matches, and both native save slots stay byte-identical
after current-source refusal. A malformed header or a header with the
current gameplay identity must not report a verified version mismatch.
Successful historical opening is not a migration.
