extends Node
## WorldEvents — the single, pure signal bus for cross-system communication.
## See ARCHITECTURE.md §5 / §12. No state lives here; only signals.
##
## Rule: cross-cutting side effects between systems travel through these
## signals, never through direct calls into another system's internals
## (AI_RULES.md Rule 5). Reading another system's public query methods is
## fine; this bus is for *events*.
##
## Only signals actually emitted in the current phase are declared here.
## New systems add their own signals as they are built — do not
## speculatively declare unused ones.

# --- Time (TimeManager, GAME_SYSTEMS.md §1) ---
signal minute_passed(day_index: int, minutes_into_day: int)
signal time_block_changed(old_block: int, new_block: int)
signal day_started(day_index: int)
## The player rested: many minutes pass at once (the HUD covers it with a fade).
signal time_skipped()

# --- Weather (WeatherManager, GAME_SYSTEMS.md §2, M2.3) ---
## Emitted when the weather state changes (day-boundary roll or the optional
## intra-day transition). States are WeatherTypes.State values.
signal weather_changed(old_state: int, new_state: int)

# --- World / scene loading (ARCHITECTURE.md §3) ---
signal region_loaded(scene_path: String)
signal location_entered(scene_path: String)
signal location_exited()
## Requests handled by the world root (kept decoupled from interactables).
signal location_transition_requested(scene_path: String, spawn_name: String)
signal location_exit_requested()

# --- Interaction (GAME_SYSTEMS.md §3) ---
## Emitted when the player's focused interactable changes (or clears → null).
signal interaction_target_changed(interactable: Node)
signal interacted(interactable: Node)

# --- Inventory (GAME_SYSTEMS.md §9) ---
signal inventory_changed()

# --- Story (StoryState) ---
## Quest progress or story flags changed.
signal story_changed()
## A short message for the player ("ได้ ข้าวสาร x1").
signal notice_posted(text: String)

## The player wants to cook at a hearth.
signal cooking_requested()
## The village baskets were opened to sell something.
signal trade_requested()
## Tetsu's counter, the shelves of the book house (shown once any talk is over).
signal shop_requested()
signal library_requested()
## The long table in the big hall.
signal hall_requested()
## A placed sign wants words.
signal sign_requested(uid: String)
## A placed piece appeared, moved or went ("" = all of them, after loading).
signal placed_changed(uid: String)
## Build mode started, stopped, or holds something else.
signal building_changed()
## The page for the live talk's key and model was asked for.
signal ai_settings_requested()
## A conversation goes on somewhere else: villager and player are both there now.
signal scene_moved(place: String)
## The old koi came up, and Haruki's story reached its end.
signal koi_rose()
signal ending_reached()
## The player wants to fish; `spot` is where the line lands.
signal fishing_requested(spot: Vector3)

# --- Save/load (ARCHITECTURE.md §11) ---
signal game_saved()
signal game_loaded()
signal autosaved(reason: String)

# --- App lifecycle (MOBILE_FIRST.md §23) ---
signal app_paused()
signal app_resumed()
