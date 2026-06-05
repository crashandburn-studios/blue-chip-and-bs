# Tech Debt Register

Tracks advisory deviations and known gaps flagged during story completion.
Updated by `/story-done` when user selects "Close and log tech debt".

---

- **2026-06-05** (ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates): `DISCOVERY_ACQUIRED` (4th discovery state `"ACQUIRED"`) was added to `ArtworkItem` beyond ADR-0005's three-state spec (`UNKNOWN`, `SCOUTED_REMOTE`, `SCOUTED_IN_PERSON`). The state is semantically correct (owned artworks have full field visibility) and is tested, but ADR-0005's constants block and state machine description should be updated to document it officially. — tracked from `production/epics/artwork-system/story-001-artwork-item-data-model.md`
