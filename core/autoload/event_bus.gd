extends Node
## Cross-system broadcasts only (TDD §7, "EventBus usage rules"). Signals, no state. Parent and child
## communication uses direct calls and the node's own signals, not this bus.
## As the first autoload it also runs the owner-review build's fail-closed check (OwnerReviewGuard) at `_ready`, before
## any later autoload or scene: inert without the `owner_review` feature.

## The player's interaction target changed. `verb` is the prompt text ("Open", "Inspect"); an empty
## `verb` means there is no target and the prompt hides. Sent by the player's Interactor; read by the UI.
signal interaction_prompt_changed(verb: String)

## An Inspectable was used. The UI shows `lines` one page at a time, then sends `inspect_closed`.
## Demo text in M4; not a dialogue system (dialogue is M5).
signal inspect_requested(lines: PackedStringArray)

## The inspect notice was dismissed. The player resumes control.
signal inspect_closed

## The player used an NPC's interaction. The dialogue box opens `dialogue` at `start` (a title in the
## dialogue file; empty means the file's first). M5 plan D8 (GDD §8A, TDD §8.4, §9).
signal npc_talk_requested(character_id: StringName, dialogue: Resource, start: String)

## A conversation opened. The player's Interactor blocks input until `dialogue_ended`. M5 plan D9.
signal dialogue_started(character_id: StringName)

## The conversation with `character_id` closed. The player resumes control.
signal dialogue_ended(character_id: StringName)

## The player used a save point (M6): the save menu opens for that checkpoint. `spawn_id` is where a load
## puts the player. `autosave_error` is the result of the autosave the save point made first (OK, or why
## it failed), so the menu can tell the player (code review M6).
signal save_point_used(location_id: StringName, spawn_id: StringName, autosave_error: Error)

## A menu opened or closed (M6: pause, save, load, debug). The player's Interactor blocks input with the
## reason `&"menu_<menu_id>"` between the two, so menus can't release each other's block.
signal menu_opened(menu_id: StringName)
signal menu_closed(menu_id: StringName)

## Enhanced Senses turned on or off (M7, investigation mode; GDD §9 abilities, Art Bible §8.3). Clue
## highlights and SensesReveal components follow it.
signal senses_changed(active: bool)

## A Hurtbox took a hit (M8, TDD §4.3). Combat presentation (hit flash, hit-stop, screen shake, particles)
## follows it, so actors need no reference to it. `hurtbox.get_flash_visual()` is what flashes.
signal hit_landed(info: DamageInfo, hurtbox: Hurtbox)

## Adrian's Health changed (M8). Sent by the player whenever it changes, and once when the player enters the
## tree. The HUD follows it.
signal player_health_changed(current: int, maximum: int)

## Adrian's Health reached 0 (M8 plan D10). Main takes him back to the last checkpoint.
signal player_died

## Adrian stands at the checkpoint again after dying, at full Health, with control (M8 plan D10).
signal player_respawned

## The player used the HQ's operations board (M9 plan D5). The board screen opens; it plans only at dusk and
## otherwise shows tonight's plan.
signal operations_board_requested

## The player used an HQ facility slot (M9 plan D10). The build prompt opens for `facility_id`.
signal facility_slot_used(facility_id: StringName)

## The player used the HQ's roster station (M10 plan §3, D3). The roster panel opens: each known recruit's
## state and loyalty band in words, and the recruit and turn actions, which go through the recruitment flow.
signal roster_requested

## The player used the HQ's map table (M11 plan F10). The politics screen opens: per family, its name, Adrian's
## intelligence in words and what he knows of it (Factions.assessment), never a number (Q-51, GDD §1A.5).
signal politics_requested

## M14 (plan E10, owner R19): Adrian stands behind an unaware enemy within feeding reach, so holding `feed` would
## be a stealth takedown; the enemy shows a crimson rim and the feed prompt. Sent once per opportunity: again
## only after the opportunity ended (he moved off, it noticed him, another target became the nearest).
signal takedown_available(enemy: Node2D)

## M14 (plan E8, owner R20): the player used the HQ's chart table (MapTable). The map of Gravenholm opens
## (ui/map/map_screen.gd); its family reports are the M11 politics screen (`politics_requested`).
signal map_requested


func _ready() -> void:
	OwnerReviewGuard.enforce(get_tree())
