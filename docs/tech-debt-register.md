# Tech Debt Register

Tracks advisory deviations and known gaps flagged during story completion.
Updated by `/story-done` when user selects "Close and log tech debt".

---

- **2026-06-05** (ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates): `DISCOVERY_ACQUIRED` (4th discovery state `"ACQUIRED"`) was added to `ArtworkItem` beyond ADR-0005's three-state spec (`UNKNOWN`, `SCOUTED_REMOTE`, `SCOUTED_IN_PERSON`). The state is semantically correct (owned artworks have full field visibility) and is tested, but ADR-0005's constants block and state machine description should be updated to document it officially. — tracked from `production/epics/artwork-system/story-001-artwork-item-data-model.md`
- **2026-06-05** (CharacterDefinition Schema + Catalog Load + Availability Window Evaluation): Story-002 scope items pre-implemented in Story-001: `apply_act_variant()`, `_character_definition_to_dict()`, `_apply_variant()`, `set_permanently_departed()` full logic, `_catalog_reload_count` increment, `character_definition_reloaded.emit()`, `_serialize()`, `_deserialize()`. All are tested (65 tests). Story-002 must formally register `"npc_state"` serializer with SaveSystem and acknowledge these methods as pre-implemented — no re-implementation needed. — tracked from `production/epics/npc-character-system/story-001-character-definition-and-catalog-load.md`
